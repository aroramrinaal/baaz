// Requests the rules can carry out themselves, and their end. A turn number tells a request from the
// ones before it, so that whatever an older one still reports is thrown away.

import AppKit

extension Model {
    func begin(_ reading: Reading) {
        endLocal()
        dropBrakes()
        localTurn += 1
        let mine = localTurn
        timing = ""
        pending = nil  // a request that still waits for the brain gives way to this one
        let begun = takeEarly()
        run = Run(reading.request)
        begun?.moves.forEach { run?.add($0) }
        // The cursor is drawn on this; nothing is captured.
        Overlay.shared.cover(hands.area())
        let work = LocalRun(reading, after: begun?.work, hands: hands, ask: { [asking] in await asking.ask($0) }, show: { [weak self] move in
            guard let self, mine == self.localTurn else { return }
            Diary.note("rule: \(move.label) \(move.place)")
            self.run?.add(move)
        }, held: { [weak self] in await self?.waitWhileHeld() ?? false })
        local = Task { [weak self] in
            let end = await work.carryOut()
            guard let self, mine == self.localTurn, !Task.isCancelled else { return }
            self.local = nil
            switch end {
            case .done(let reply): self.run?.end(.done, reply)
            case .failed(let reply): self.run?.end(.failed, reply)
            case .declined(let reply): self.run?.end(.stopped, reply)
            case .handOver(let rest):
                self.run?.sent = rest
                self.goLive(rest)
            }
        }
    }

    /// Drops the local request, a question it may have open, and the keys it may still hold.
    func endLocal() {
        guard local != nil else { return }
        localTurn += 1
        local?.cancel()
        local = nil
        asking.answer(.no)
        hands?.drop()  // none in a check
    }
}
