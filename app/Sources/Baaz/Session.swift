// One connection to the brain: a screenshot every 100 ms while working, actions down to the hands.
// Actions are carried out in order; one counts as done once the hands have got through all of it.
// The action's text is sent whole as it grows; each piece is carried out as soon as complete.

import Foundation

final class Session {
    nonisolated(unsafe) static var every = 100.0

    var onReady: (() -> Void)?
    var onAction: ((_ number: Int, _ text: String, _ final: Bool) -> Void)?
    var onTurn: (([String: Any]) -> Void)?
    var onError: ((String) -> Void)?
    var onClosed: (() -> Void)?

    private let link: Link, eyes: Eyes, hands: Hands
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
    private var working = false
    private var stopping = false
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

    private func tick() {
        if !closed, working { look(skipIfBusy: true) }
    }

    private func look(skipIfBusy: Bool) {
        if skipIfBusy, link.waiting > 0 { return }
        guard let jpeg = eyes.look() else { return }
        var header: [String: Any] = ["n": frames, "t": Clock.ms(), "acted": acted]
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
