// What the bar and card show, and the life of a session: paused, connecting, ready, working.
// Paused means nothing is captured or clicked; every event from an old session is ignored.
// A failed start is not retried: it says why, pauses and gives the request back to the field.

import AppKit
import SwiftUI

@MainActor final class Model: ObservableObject {
    enum State: String { case connecting, ready, working, off = "paused", lost = "no brain" }

    @Published var state = State.off { didSet { Overlay.shared.working(state == .working) } }
    @Published var run: Run? { didSet { if run?.outcome != oldValue?.outcome { keepRun() } } }
    @Published var typed = ""
    @Published var timing = ""
    @Published var trouble: Trouble?
    @Published var composing = false
    @Published var hoveringCard = false

    var busy: Bool { state == .working || (state == .connecting && pending != nil) }
    var expanded: Bool { composing || !typed.isEmpty || run != nil || trouble != nil }
    private(set) var pending: String?

    private let eyes = Eyes()
    private var hands: Hands!
    private var session: Session?
    private var stopKey: StopKey?
    private var capturing = false
    private var epoch = 0
    private var seeTurn = 0
    private var dismissing: DispatchWorkItem?

    func start() {
        hands = Hands(area: { [eyes] in eyes.area })
        hands.keepPointer = true
        Overlay.shared.glide = 0.12
        let hands = hands!
        Eyes.agent = { hands.pointer }
        hands.beforePointing = { points in DispatchQueue.main.sync { MainActor.assumeIsolated { Panel.stepAside(for: points) } } }
        hands.show = { name, points, text in MainActor.assumeIsolated { Overlay.shared.act(name, points, text) } }

        listenForStop()
        eyes.onBlind = { [weak self] in Task { @MainActor in self?.seeAgain() } }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.seeAgain() }
        }
    }

    /// Esc can only be heard once Accessibility is allowed, so this is tried again until it works.
    private func listenForStop() {
        guard stopKey?.works != true else { return }
        stopKey = StopKey { [weak self] in self?.stop() }
    }

    func send() {
        let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        guard Permission.control.isGranted else { trouble = .permission(.control); return }
        listenForStop()
        typed = ""
        trouble = nil
        Panel.giveBackKeys()
        if session != nil, state == .ready || state == .working { say(text) } else {
            pending = text
            run = Run(text)
            if state == .off { toggle() }
        }
    }

    func stop() {
        guard state != .off else { return }
        pending = nil
        if let session { session.stop(); state = .ready }
        run?.end(.stopped)
        Overlay.shared.reset()
    }

    func dismiss() {
        if busy { stop() }
        run = nil
        trouble = nil
    }

    func pause() { if state != .off { toggle() } }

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
            run?.end(.stopped)
            old?.stop()
            shut()
            old?.close()
        }
    }

    private func open() async {
        guard !capturing, state != .off else { return }
        let mine = epoch
        capturing = true
        do { try await eyes.start() } catch {
            guard mine == epoch else { return }
            shut()
            giveUp(.permission(.screen))
            return
        }
        guard capturing, mine == epoch else { return }
        if trouble == .permission(.screen) || trouble == .blind { trouble = nil }
        Overlay.shared.cover(eyes.area)
    }

    /// Pause, say why, and put a request that never started back in the field.
    private func giveUp(_ why: Trouble) {
        state = .off
        if let text = pending, typed.isEmpty { typed = text }
        pending = nil
        run = nil
        trouble = why
    }

    private func shut() {
        guard capturing else { return }
        capturing = false
        seeTurn += 1
        Overlay.shared.reset()
        eyes.stop()
    }

    private func seeAgain() {
        guard capturing else { return }
        seeTurn += 1
        let mine = seeTurn
        hands.drop()
        eyes.stop()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            while capturing, mine == seeTurn {
                do {
                    try await eyes.start()
                    guard capturing, mine == seeTurn else { return }
                    Overlay.shared.cover(eyes.area)
                    if trouble == .blind { trouble = nil }
                    return
                } catch {
                    guard capturing, mine == seeTurn else { return }
                    eyes.stop()
                    trouble = .blind
                    try? await Task.sleep(for: .seconds(1))
                }
            }
        }
    }

    private func connect() async {
        let mine = epoch
        let endpoint: Brain.Endpoint
        do { endpoint = try await Brain.shared.find() } catch {
            guard mine == epoch else { return }
            epoch += 1
            shut()
            giveUp(Permission.key.isGranted ? .brain("\(error)") : .permission(.key))
            return
        }
        guard mine == epoch, state == .connecting else { return }
        if case .brain = trouble { trouble = nil }

        let s = Session(link: Link(url: endpoint.url, token: endpoint.token), eyes: eyes, hands: hands)
        session = s
        s.onReady = { [weak s] in Task { @MainActor in
            guard let s, self.session === s else { return }
            self.state = .ready
            if let text = self.pending { self.pending = nil; self.say(text) }
        } }
        s.onClosed = { [weak s] in Task { @MainActor in
            guard let s, self.session === s else { return }
            self.session = nil
            self.state = .lost
            self.run?.end(.failed, "Lost the connection to the brain. Ask again in a moment.")
            self.retry()
        } }
        s.onAction = { [weak s] number, text, final in Task { @MainActor in
            guard let s, self.session === s, self.state != .off, self.run?.isLive == true else { return }
            if let move = Narrator.move(text, number: number, in: FrontApp.shared.name) { self.run?.add(move) }
            guard final else { return }
            if let end = Model.ending(text) { self.finish(end.failed ? .failed : .done, end.text) } else { self.state = .working }
        } }
        s.onTurn = { [weak s] turn in Task { @MainActor in
            guard let s, self.session === s, let ms = turn["model_ms"] as? Int else { return }
            self.timing = "\(ms) ms"
        } }
        s.onError = { [weak s] message in Task { @MainActor in
            guard let s, self.session === s else { return }
            self.finish(.failed, message)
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

    /// Small talk ends with nothing done and nothing to say; then there is no card to keep.
    private func finish(_ outcome: Run.Outcome, _ reply: String) {
        state = .ready
        run?.end(outcome, reply)
        if outcome == .done, reply.isEmpty, run?.moves.isEmpty == true { run = nil }
    }

    private func say(_ text: String) {
        if run?.isLive != true || run?.request != text { run = Run(text) }
        session?.say(text)
        if session != nil { state = .working }
    }

    static func ending(_ ril: String) -> (text: String, failed: Bool)? {
        var reader = RilReader(), last: Step?
        for step in reader.feed(Substring(ril)) { last = step }
        guard case .event(let name, let arguments, _)? = last, ["done", "fail", "answer"].contains(name) else { return nil }
        let text = (arguments.first ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return (text.isEmpty && name == "fail" ? "Could not do it" : text, name == "fail")
    }

    /// A finished card stays for 20 s, and for as long as the mouse is on it.
    private func keepRun() {
        dismissing?.cancel()
        guard let run, !run.isLive else { return }
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated {
            guard let self else { return }
            if self.hoveringCard { self.keepRun() } else { self.run = nil }
        } }
        dismissing = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 20, execute: work)
    }
}
