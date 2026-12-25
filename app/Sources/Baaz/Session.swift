import Foundation

/// One connection to the brain: a screenshot every 100 ms up while it works, actions down and into the hands.
final class Session {
    /// ms between looks at the screen.
    nonisolated(unsafe) static var every = 100.0

    var onReady: (() -> Void)?
    var onAction: ((_ number: Int, _ text: String, _ final: Bool) -> Void)?
    var onTurn: (([String: Any]) -> Void)?
    var onError: ((String) -> Void)?
    var onClosed: (() -> Void)?

    private let link: Link, eyes: Eyes, hands: Hands
    private let queue = DispatchQueue(label: "session", qos: .userInteractive)
    private var timer: DispatchSourceTimer?

    /// An action as far as it has arrived.
    private struct Act {
        var reader = RilReader()
        var used = 0          // characters of its text already read
        var bad = false       // a piece of it could not be carried out: what follows builds on it
        var final = false
    }
    private var acts: [Int: Act] = [:]
    private var order = 1     // the next action to finish
    private var acted = 0     // the last action fully carried out
    private var frames = 0
    private var working = false
    private var stopping = false   // between our stop and the brain's answer to it, actions are ignored
    private var closed = false

    init(link: Link, eyes: Eyes, hands: Hands) {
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

    func say(_ text: String) {
        queue.async {
            self.working = true
            self.look(skipIfBusy: false)
            self.link.send(["type": "say", "text": text])
        }
    }

    /// Drops everything that has not been carried out yet.
    func stop() {
        hands.drop()
        queue.async {
            self.working = false
            self.stopping = true
            self.acts = [:]
            self.link.send(["type": "stop"])
        }
    }

    func close() {
        hands.drop()
        queue.async {
            self.closed = true
            self.timer?.cancel()
            self.timer = nil
            self.link.close()
        }
    }

    // MARK: Up

    private func tick() {
        if !closed, working { look(skipIfBusy: true) }
    }

    /// Sends the newest picture. While the last one is still leaving it is skipped; the next one shows the same changes.
    private func look(skipIfBusy: Bool) {
        if skipIfBusy, link.waiting > 0 { return }
        guard let jpeg = eyes.look() else { return }
        var header: [String: Any] = ["n": frames, "t": Clock.ms(), "acted": acted]
        if let p = eyes.pointer() { header["pointer"] = [p.0, p.1] }
        link.send(frame: header, jpeg: jpeg)
        frames += 1
    }

    // MARK: Down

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
            onTurn?(message)
        case "stopped":
            stopping = false
            order = (message["n"] as? Int ?? order - 1) + 1
        case "error":
            working = false
            onError?(message["message"] as? String ?? "The brain reported an error")
        default: break
        }
    }

    /// The action's whole text so far. Every piece is carried out as soon as it is complete: an event at
    /// its end, typed text as it arrives.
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
                hands.run(step) { [weak self] done in self?.link.send(["type": "did", "act": n, "done": done]) }
            }
        }
        if grew || (final && !act.final) { onAction?(n, text, final) }
        if final { act.final = true }
        acts[n] = act
        finish()
    }

    /// Actions finish in order. One counts as carried out once the hands have got through all of it.
    private func finish() {
        while let act = acts[order], act.final {
            let n = order
            order += 1
            acts[n] = nil
            hands.run(.event("noop", [], [])) { [weak self] done in
                guard let self else { return }
                self.queue.async { self.acted = max(self.acted, n) }
                self.link.send(["type": "did", "act": n, "done": done])
            }
        }
    }

    private func lost() {
        if closed { return }
        closed = true
        timer?.cancel()
        timer = nil
        hands.drop()
        onClosed?()
    }
}
