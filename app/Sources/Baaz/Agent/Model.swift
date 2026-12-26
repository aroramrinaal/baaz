// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// What the bar and card show, and the life of a session: paused, connecting, ready, working.
// Paused means nothing is captured or clicked; every event from an old session is ignored.
// A failed start is not retried: it says why, pauses and gives the request back to the field.

import AppKit
import SwiftUI

@MainActor final class Model: ObservableObject {
    enum State: String { case connecting, ready, working, off = "paused", lost = "no brain" }

    @Published var state = State.off { didSet { Overlay.shared.working(state == .working || local != nil); watchWhileBusy() } }
    @Published var run: Run? { didSet { if run?.outcome != oldValue?.outcome { if run?.isLive != true { dropBrakes() }; keepRun() } } }
    @Published var typed = ""
    @Published var timing = ""
    @Published var trouble: Trouble?
    @Published var composing = false { didSet { composing ? hold(.writing) : later { $0.letGo(.writing) } } }
    @Published var hoveringCard = false
    @Published private(set) var question: Question?
    /// A request the rules are carrying out; see Model+Local.
    @Published var local: Task<Void, Never>? { didSet { Overlay.shared.working(state == .working || local != nil); watchWhileBusy() } }
    var localTurn = 0
    @Published var voicePhase = Voice.Phase.idle { didSet { watchWhileBusy() } }
    let voice: Voice
    /// Takes a request instead of carrying it out, for checks.
    var instead: ((String) -> Void)?
    var insteadEarly: ((Command) -> Void)?
    /// What was begun while the user was still talking; see Model+Headstart.
    var early: Early?
    var earlyHold = 0, earlyTurn = 0
    /// Why it holds still for now; see Model+Pause.
    @Published var brakes = Brakes()
    var userWatch: UserWatch?
    var stillTurn = 0, stillAt = 0.0

    var busy: Bool { local != nil || isLive }
    /// The model is at work on a request, or will be as soon as it is connected.
    private var isLive: Bool { state == .working || (state == .connecting && pending != nil) }
    var expanded: Bool { voicePhase != .idle || composing || !typed.isEmpty || run != nil || trouble != nil }
    var pending: String?

    private let sight = Sight()
    let asking = Asking()
    private(set) var hands: Hands!
    private(set) var session: Session?
    private var epoch = 0
    private var dismissing: DispatchWorkItem?

    init(voice: Voice? = nil) {
        self.voice = voice ?? Voice()
        asking.onChange = { [weak self] in self?.question = $0 }
        hearVoice()
    }

    func start() {
        let eyes = sight.eyes
        // Local steps need no capture, so there may be no captured area yet.
        hands = Hands(area: { [eyes] in eyes.area.width > 1 ? eyes.area : CGDisplayBounds(CGMainDisplayID()) })
        hands.keepPointer = true
        Overlay.shared.glide = 0.12
        let hands = hands!
        Eyes.agent = { hands.pointer }
        hands.beforePointing = { points in DispatchQueue.main.sync { MainActor.assumeIsolated { Panel.stepAside(for: points) } } }
        hands.show = { name, points, text in MainActor.assumeIsolated { Overlay.shared.act(name, points, text) } }

        watchUser()
        AppShelf.shared.refresh()
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { _ in Reach.shared.restNow() }
        sight.onBlind = { [weak self] in self?.seeAgain() }
        sight.start()
    }

    func send() {
        let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        Diary.note("ASK \(text)")
        if busy, question == nil {
            if brakes.isOn, PauseWords.isGoOn(text) { return heardPause { carryOn() } }
            if PauseWords.isWait(text) { return heardPause { hold(.asked) } }
        }
        let reading = RuleReader(apps: AppShelf.shared.index).read(text)
        if reading?.isStop == true {
            typed = ""
            Panel.giveBackKeys()
            stop()
            return
        }
        if question != nil, Question.read(text) != .none {
            typed = ""
            Panel.giveBackKeys()
            asking.answer(Question.read(text))
            return
        }
        if let instead { typed = ""; instead(text); return }
        guard Permission.control.isGranted else { trouble = .permission(.control); return }
        // Asking for something else is a no to what the model wanted to do.
        if question != nil, isLive { stop() }
        typed = ""
        trouble = nil
        Panel.giveBackKeys()
        if let reading, !isLive { begin(reading) } else {
            endLocal()
            goLive(text)
        }
    }

    private func heardPause(_ act: () -> Void) {
        typed = ""
        Panel.giveBackKeys()
        act()
    }

    /// What was asked for just now is carried out before this.
    func later(_ act: @escaping @MainActor (Model) -> Void) {
        DispatchQueue.main.async { [weak self] in MainActor.assumeIsolated { if let self { act(self) } } }
    }

    /// The model looks at the screen and works on `text`.
    func goLive(_ text: String) {
        Diary.note("to the model")
        if let begun = takeEarly(), let work = begun.work {
            run = Run(text)
            begun.moves.forEach { run?.add($0) }
            let hold = earlyHold
            Task {
                let done = await work.value.compactMap(\.alreadyDone)
                guard hold == earlyHold, run?.isLive == true else { return }
                let whole = done.isEmpty ? text : text + " (Already done: \(done.joined(separator: ", ")).)"
                run?.sent = whole
                goLive(whole)
            }
            return
        }
        if session != nil, state == .ready || state == .working { say(text) } else {
            pending = text
            if run?.isLive != true || run?.sent != text { run = Run(text) }
            if state == .off { toggle() }
        }
    }

    func answer(_ answer: Question.Answer) {
        Panel.giveBackKeys()
        asking.answer(answer)
    }

    func stop() {
        voice.cancel()
        dropEarly()
        brakes = Brakes()
        stillAt = 0
        if local != nil {
            endLocal()
            run?.end(.stopped)
            Overlay.shared.reset()
            return
        }
        guard state != .off else { run?.end(.stopped); return }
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

    func pause() {
        if local != nil { stop() }
        Reach.shared.rest()
        if state != .off { toggle() }
    }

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
            sight.shut()
            old?.close()
        }
    }

    private func open() async {
        let mine = epoch
        guard state != .off else { return }
        await sight.open(
            isCurrent: { [weak self] in self?.epoch == mine },
            onSuccess: { [weak self] in
                guard let self else { return }
                if self.trouble == .permission(.screen) || self.trouble == .blind { self.trouble = nil }
            },
            onFailure: { [weak self] in self?.giveUp(.permission(.screen)) }
        )
    }

    /// Pause, say why, and put a request that never started back in the field.
    private func giveUp(_ why: Trouble) {
        state = .off
        if let text = pending, typed.isEmpty { typed = text }
        pending = nil
        if local == nil { run = nil }
        trouble = why
    }

    private func seeAgain() {
        sight.seeAgain(
            dropHands: { [weak self] in self?.hands?.drop() },
            onSuccess: { [weak self] in
                guard let self else { return }
                if self.trouble == .blind { self.trouble = nil }
            },
            onFailure: { [weak self] in self?.trouble = .blind }
        )
    }

    private func connect() async {
        let mine = epoch
        let endpoint: Brain.Endpoint
        do { endpoint = try await Brain.shared.find() } catch {
            guard mine == epoch else { return }
            epoch += 1
            sight.shut()
            giveUp(Permission.key.isGranted ? .brain("\(error)") : .permission(.key))
            return
        }
        guard mine == epoch, state == .connecting else { return }
        if case .brain = trouble { trouble = nil }

        let s = Session(link: Link(url: endpoint.url, token: endpoint.token), eyes: sight.eyes, hands: hands, ask: { [asking] in await asking.ask($0) })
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
            if self.local == nil { self.run?.end(.failed, "Lost the connection to the brain. Ask again in a moment.") }
            self.retry()
        } }
        s.onAction = { [weak s] number, text, final, name in Task { @MainActor in
            guard let s, self.session === s, self.state != .off, self.local == nil, self.run?.isLive == true else { return }
            if let move = Narrator.move(text, number: number, in: FrontApp.shared.name, calling: name) { self.run?.add(move) }
            guard final else { return }
            if let end = Model.ending(text) { self.finish(end.failed ? .failed : .done, end.text) } else { self.state = .working }
        } }
        s.onChecking = { [weak s] number in Task { @MainActor in
            guard let s, self.session === s, self.local == nil else { return }
            self.run?.add(Narrator.secondLook(number))
        } }
        s.onRefused = { [weak s] answer in Task { @MainActor in
            guard let s, self.session === s, self.local == nil else { return }
            self.wasRefused(answer)
        } }
        s.onTurn = { [weak s] turn in Task { @MainActor in
            guard let s, self.session === s, self.local == nil, let ms = turn["model_ms"] as? Int else { return }
            self.timing = "\(ms) ms"
        } }
        s.onError = { [weak s] message in Task { @MainActor in
            guard let s, self.session === s, self.local == nil else { return }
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

    /// The user said no to an action, or nothing; the session has already stopped.
    private func wasRefused(_ answer: Question.Answer) {
        guard state == .working, let run, run.isLive else { return }
        let say = Replies(tongue: Tongue.guess(run.request))
        state = .ready
        self.run?.end(.stopped, answer == .no ? say.left : say.noAnswer)
        Overlay.shared.reset()
    }

    /// Small talk ends with nothing done and nothing to say; then there is no card to keep.
    private func finish(_ outcome: Run.Outcome, _ reply: String) {
        state = .ready
        run?.end(outcome, reply)
        if outcome == .done, reply.isEmpty, run?.moves.isEmpty == true { run = nil }
    }

    private func say(_ text: String) {
        if run?.isLive != true || run?.sent != text { run = Run(text) }
        session?.say(text, request: run?.request ?? text)
        if session != nil { state = .working }
        carryOn()
    }

    /// A finished card stays for 20 s, and for as long as the mouse is on it.
    private func keepRun() {
        dismissing?.cancel()
        guard let run, !run.isLive else { return }
        Diary.note("END \(run.outcome.map { "\($0)" } ?? "") \(run.reply)")
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated {
            guard let self else { return }
            if self.hoveringCard { self.keepRun() } else { self.run = nil }
        } }
        dismissing = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 20, execute: work)
    }
}
