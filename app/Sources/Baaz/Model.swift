import AppKit
import SwiftUI

/// What the pill shows, and the life of a session: paused, connecting, ready, working.
@MainActor final class Model: ObservableObject {
    enum State: String { case connecting, ready, working, off = "paused", lost = "no brain" }

    /// Paused until the first request: nothing is captured, nothing is clicked.
    @Published var state = State.off { didSet { Overlay.shared.working(state == .working) } }
    /// What was asked: under the pill for a while.
    @Published var words = "" { didSet { fade() } }
    @Published var action = ""
    @Published var timing = ""
    @Published var typed = ""
    @Published var problem = ""
    /// What it did or found, once it is done: under the pill until the next request, or 20 s.
    @Published var result = "" { didSet { if !result.isEmpty { words = "" }; keepResult() } }
    @Published var failed = false

    var chip: (text: String, isProblem: Bool)? { !problem.isEmpty ? (problem, true) : words.isEmpty ? nil : (words, false) }
    private(set) var pending: String?

    private let eyes = Eyes()
    private var hands: Hands!
    private var session: Session?
    private var stopKey: StopKey?
    private var running = false
    private var epoch = 0          // goes up with every pause and play: what an older one started is ignored
    private var seeTurn = 0
    private var fading: DispatchWorkItem?, resultFading: DispatchWorkItem?

    func start() {
        hands = Hands(area: { [eyes] in eyes.area })
        hands.keepPointer = true
        Overlay.shared.glide = 0.12
        let hands = hands!
        Eyes.agent = { hands.pointer }
        hands.show = { name, points, text in MainActor.assumeIsolated { Overlay.shared.act(name, points, text) } }

        if !CGPreflightScreenCaptureAccess() { CGRequestScreenCaptureAccess() }
        if !AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) {
            problem = "Allow Baaz under Privacy & Security: Accessibility, then start it again"
        }
        stopKey = StopKey { [weak self] in self?.stop() }
        eyes.onBlind = { [weak self] in Task { @MainActor in self?.seeAgain() } }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.seeAgain() }
        }
    }

    // MARK: What the user does

    /// Typed: said at once, or as soon as it is connected.
    func send() {
        let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        typed = ""
        guard !text.isEmpty else { return }
        Panel.giveBackKeys()
        if session != nil, state == .ready || state == .working { say(text) } else {
            pending = text
            result = ""
            words = text
            if state == .off { toggle() }
        }
    }

    /// Esc, or the stop button.
    func stop() {
        guard state != .off else { return }
        pending = nil
        if let session { session.stop(); state = .ready }
        action = "stopped"
        Overlay.shared.reset()
    }

    /// The ×: pause, and quit when paused.
    func close() { if state == .off { NSApp.terminate(nil) } else { toggle() } }

    func toggle() {
        epoch += 1
        if state == .off {
            let mine = epoch
            state = .connecting
            Task {
                await open()
                guard mine == epoch, state != .off else { return }
                await connect()
            }
        } else {
            let old = session
            session = nil
            state = .off
            pending = nil
            old?.stop()
            shut()
            old?.close()
        }
    }

    // MARK: The screen

    private func open() async {
        guard !running, state != .off else { return }
        let mine = epoch
        running = true
        do { try await eyes.start() } catch {
            guard mine == epoch else { return }
            shut()
            state = .off
            pending = nil
            problem = "Allow Baaz under Privacy & Security: Screen Recording, then start it again"
            return
        }
        guard running, mine == epoch else { return }
        if problem.contains("Screen Recording") { problem = "" }
        Overlay.shared.cover(eyes.area)
    }

    private func shut() {
        guard running else { return }
        running = false
        seeTurn += 1
        Overlay.shared.reset()
        eyes.stop()
    }

    /// A display came or went, or the capture has ended: the picture and the place of a click no longer
    /// belong together. What is pending is dropped, and it looks afresh until that works or the user pauses.
    private func seeAgain() {
        guard running else { return }
        seeTurn += 1
        let mine = seeTurn
        hands.drop()
        eyes.stop()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))      // such changes come in several steps
            while running, mine == seeTurn {
                do {
                    try await eyes.start()
                    guard running, mine == seeTurn else { return }
                    Overlay.shared.cover(eyes.area)
                    if problem.hasPrefix("The screen") { problem = "" }
                    return
                } catch {
                    guard running, mine == seeTurn else { return }
                    eyes.stop()
                    problem = "The screen cannot be seen just now, trying again."
                    try? await Task.sleep(for: .seconds(1))
                }
            }
        }
    }

    // MARK: The brain

    private func connect() async {
        let mine = epoch
        let endpoint: Brain.Endpoint
        do { endpoint = try await Brain.shared.find() } catch {
            guard mine == epoch else { return }
            // Starting it again would fail the same way: say why and pause.
            epoch += 1
            shut()
            state = .off
            pending = nil
            problem = "\(error)"
            return
        }
        guard mine == epoch, state == .connecting else { return }
        if problem.hasPrefix("SARVAM") || problem.contains("brain") { problem = "" }

        let s = Session(link: Link(url: endpoint.url, token: endpoint.token), eyes: eyes, hands: hands)
        session = s
        // An event queued on an old connection must not change a paused or reconnected pill.
        s.onReady = { [weak s] in Task { @MainActor in
            guard let s, self.session === s else { return }
            self.state = .ready
            if let text = self.pending { self.pending = nil; self.say(text) }
        } }
        s.onClosed = { [weak s] in Task { @MainActor in
            guard let s, self.session === s else { return }
            self.session = nil
            self.state = .lost
            self.retry()
        } }
        s.onAction = { [weak s] _, text, final in Task { @MainActor in
            guard let s, self.session === s, self.state != .off else { return }
            if text != "«noop!»" { self.action = text }
            guard final else { return }
            self.state = ["done!", "fail!", "answer!"].contains { text.contains($0) } ? .ready : .working
            if let end = Model.ending(text) {
                self.failed = end.failed
                self.result = end.text
                if end.text.isEmpty { self.words = "" }
            }
        } }
        s.onTurn = { [weak s] turn in Task { @MainActor in
            guard let s, self.session === s, let ms = turn["model_ms"] as? Int else { return }
            self.timing = "answers in \(ms) ms"
        } }
        s.onError = { [weak s] message in Task { @MainActor in
            guard let s, self.session === s else { return }
            self.state = .ready
            self.failed = true
            self.result = message
        } }
        s.start()
    }

    private func retry() {
        let mine = epoch
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            guard self.session == nil, self.state == .lost, self.epoch == mine else { return }
            self.state = .connecting
            Task { await self.connect() }
        }
    }

    private func say(_ text: String) {
        result = ""
        words = text
        session?.say(text)
        if session != nil { state = .working }
    }

    // MARK: What stays under the pill

    /// done!"text", fail!"text", answer!"text": what to tell the user at the end, and whether it failed.
    static func ending(_ ril: String) -> (text: String, failed: Bool)? {
        var reader = RilReader(), last: Step?
        for step in reader.feed(Substring(ril)) { last = step }
        guard case .event(let name, let arguments, _)? = last, ["done", "fail", "answer"].contains(name) else { return nil }
        let text = (arguments.first ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        // An empty done! is its answer to talk that was not meant for it: nothing to show.
        return (text.isEmpty && name == "fail" ? "Could not do it" : text, name == "fail")
    }

    private func fade() {
        fading?.cancel()
        guard !words.isEmpty else { return }
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated {
            guard let self else { return }
            if self.state == .working { self.fade() } else { self.words = "" }
        } }
        fading = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 8, execute: work)
    }

    private func keepResult() {
        resultFading?.cancel()
        guard !result.isEmpty else { return }
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.result = "" } }
        resultFading = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 20, execute: work)
    }
}
