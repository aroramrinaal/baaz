// One connection to the brain: a screenshot every 100 ms while working, actions down to the hands.
// Actions are carried out in order; one counts as done once the hands have got through all of it.
// The action's text is sent whole as it grows; each piece goes to the gate as soon as it is complete,
// and waits there for the ones before it. While the gate looks or asks, no screenshots are sent.

import Foundation

final class Session: @unchecked Sendable {
    nonisolated(unsafe) static var every = 100.0

    var onReady: (() -> Void)?
    var onAction: ((_ number: Int, _ text: String, _ final: Bool) -> Void)?
    var onTurn: (([String: Any]) -> Void)?
    var onError: ((String) -> Void)?
    var onClosed: (() -> Void)?
    /// The user did not allow an action, and the session has stopped.
    var onRefused: ((Question.Answer) -> Void)?

    private let link: Link, eyes: Eyes, hands: Hands
    private let ask: @MainActor (Question) async -> Question.Answer
    private let line = GateLine()
    private lazy var gate = makeGate()
    private var gates = 0
    private let queue = DispatchQueue(label: "session", qos: .userInteractive)
    private var timer: DispatchSourceTimer?

    private struct Act {
        var reader = RilReader()
        var used = 0
        var bad = false
        var final = false
    }
    private var acts: [Int: Act] = [:]
    private var order = 1
    private var acted = 0
    private var frames = 0
    private var stillness = Stillness()
    private var working = false
    private var checking = false
    private var closed = false
    /// Set at once, from any thread, so that nothing that was on its way still gets through.
    private var stopping: Bool {
        get { lock.lock(); defer { lock.unlock() }; return isStopping }
        set { lock.lock(); isStopping = newValue; lock.unlock() }
    }
    private var isStopping = false
    private let lock = NSLock()

    init(link: Link, eyes: Eyes, hands: Hands, ask: @escaping @MainActor (Question) async -> Question.Answer) {
        self.ask = ask
        self.link = link
        self.eyes = eyes
        self.hands = hands
    }

    func start() {
        link.onMessage = { [weak self] message in self?.queue.async { self?.receive(message) } }
        link.onClosed = { [weak self] in self?.queue.async { self?.lost() } }
        link.open()
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: queue)
        timer.schedule(deadline: .now() + .milliseconds(50), repeating: .microseconds(Int(Session.every * 1000)), leeway: .nanoseconds(0))
        timer.setEventHandler { [weak self] in self?.tick() }
        timer.resume()
        self.timer = timer
    }

    /// `request` is all that the user asked for, when `text` is only what is left of it.
    func say(_ text: String, request: String) {
        Reach.shared.wakeFront()
        queue.async {
            self.gate.hear(request, alsoBefore: self.working)
            self.working = true
            self.look(skipIfBusy: false)
            self.link.send(["type": "say", "text": text])
        }
    }

    func stop() {
        stopping = true
        drop()
        queue.async {
            self.drop()  // for what came in meanwhile
            self.gate = self.makeGate()
            self.working = false
            self.checking = false
            self.acts = [:]
            self.link.send(["type": "stop"])
        }
    }

    private func drop() {
        line.drop()
        hands.drop()
    }

    private func makeGate() -> Gate {
        gates += 1
        let mine = gates  // what an older gate still reports is thrown away
        return Gate(senses: .live(link: link, hands: hands, onHold: { [weak self] checking in
            self?.queue.async { if let self, self.gates == mine { self.checking = checking } }
        }, ask: ask))
    }

    func close() {
        drop()
        queue.async {
            self.closed = true
            self.timer?.cancel()
            self.timer = nil
            self.link.close()
        }
    }

    private func tick() {
        if !closed, working, !checking { look(skipIfBusy: true) }
    }

    private func look(skipIfBusy: Bool) {
        if skipIfBusy, link.waiting > 0 { return }
        stillness.take(eyes.picture)
        guard let jpeg = eyes.look() else { return }
        var header: [String: Any] = ["n": frames, "t": Clock.ms(), "acted": acted, "changed": stillness.hasChanged, "moving": stillness.isMoving]
        if let p = eyes.pointer() { header["pointer"] = [p.0, p.1] }
        link.send(frame: header, jpeg: jpeg)
        frames += 1
    }

    private func receive(_ message: [String: Any]) {
        switch message["type"] as? String {
        case "hello":
            if let u = message["units"] as? [Double], u.count == 2 { hands.units = (u[0], u[1]) }
            onReady?()
        case "action":
            guard let n = message["n"] as? Int, let text = message["text"] as? String else { return }
            action(n, text, final: message["final"] as? Bool ?? false)
        case "turn":
            if message["resting"] as? Bool == true { working = false }
            Diary.note("#\(message["n"] ?? "") model took \(message["model_ms"] ?? "") ms")
            onTurn?(message)
        case "stopped":
            stopping = false
            order = (message["n"] as? Int ?? order - 1) + 1
        case "error":
            working = false
            Diary.note("ERROR \(message["code"] ?? "") \(message["message"] ?? "")")
            onError?(message["message"] as? String ?? "The brain reported an error")
        default: break
        }
    }

    private func action(_ n: Int, _ text: String, final: Bool) {
        guard !stopping, n >= order else { return }
        var act = acts[n] ?? Act()
        let grew = text.count > act.used
        if grew {
            let steps = act.reader.feed(text.dropFirst(act.used))
            act.used = text.count
            for step in steps where !act.bad {
                if let problem = Hands.problem(step) {
                    act.bad = true
                    link.send(["type": "error", "act": n, "error": problem])
                    continue
                }
                let gate = gate, ticket = hands.ticket
                line.add { [weak self] in await self?.carryOut(step, act: n, through: gate, ticket: ticket) }
            }
        }
        if final, !act.final { Diary.note("#\(n) \(Diary.quiet(text))") }
        if grew || (final && !act.final) { onAction?(n, text, final) }
        if final { act.final = true }
        acts[n] = act
        if final, !text.contains("«noop!") { stillness.acted() }
        finish()
    }

    private func finish() {
        while let act = acts[order], act.final {
            let n = order
            order += 1
            acts[n] = nil
            let ticket = hands.ticket
            line.add { [weak self] in
                guard let self, let done = await self.hands.carry(.event("noop", [], []), ticket: ticket) else { return }
                self.queue.async { self.acted = max(self.acted, n) }
                self.link.send(["type": "did", "act": n, "done": done])
            }
        }
    }

    private func carryOut(_ step: Step, act: Int, through gate: Gate, ticket: Int) async {
        let start = Clock.ms(), outcome = await gate.pass(step, act: act, ticket: ticket)
        if case .event("noop", _, _) = step {} else { Diary.note("#\(act) \(outcome.name) after \(Int(Clock.ms() - start)) ms") }
        switch outcome {
        case .done(let time): link.send(["type": "did", "act": act, "done": time, "field": gate.isInField])
        case .skipped(let why): link.send(["type": "error", "act": act, "error": why])
        case .dropped: break
        case .refused(let answer):
            link.send(["type": "error", "act": act, "error": "the user did not allow it"])
            stop()
            onRefused?(answer)
        }
    }

    private func lost() {
        if closed { return }
        closed = true
        timer?.cancel()
        timer = nil
        drop()
        onClosed?()
    }
}
