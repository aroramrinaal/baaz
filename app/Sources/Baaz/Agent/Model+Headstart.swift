// Acting while the user is still talking; what may be begun is decided in Local/Headstart. The final words
// go the usual way, and whatever carries them out first waits for this and does not do it again.

import AppKit

/// What was begun during one hold.
struct Early {
    var start: Headstart
    /// Ends with the commands that worked, in order.
    var work: Task<[Command], Never>?
    var moves: [Move] = []
}

extension Model {
    /// Words that stay the same this long are taken to be a finished thought.
    private static let settling = 0.3

    func hearSoFar(_ words: String) {
        guard voicePhase.isHeld, !busy, question == nil else { return }
        if early == nil { early = Early(start: Headstart(apps: AppShelf.shared.index)) }
        begin(from: words, settled: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.settling) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.voicePhase.isHeld, self.voice.words == words, !self.busy, self.question == nil else { return }
                self.begin(from: words, settled: true)
            }
        }
    }

    private func begin(from words: String, settled: Bool) {
        while let command = early?.start.next(words, settled: settled) {
            Diary.note("while talking: \(command)")
            if let insteadEarly { insteadEarly(command); continue }
            carryOutEarly(command, words)
        }
    }

    private func carryOutEarly(_ command: Command, _ words: String) {
        earlyTurn += 1
        let hold = earlyHold, before = early?.work
        trouble = nil
        if early?.work == nil { run = Run(words) }
        Overlay.shared.cover(hands.area())
        let reading = Reading(request: words, parts: [Reading.Part(command: command, start: words.startIndex)], tongue: Tongue.guess(words))
        let work = LocalRun(reading, hands: hands, ask: { _ in .no }, show: { [weak self] move in
            guard let self, hold == self.earlyHold else { return }
            // Far below the numbers of the steps that come after.
            let move = Move(id: -1000 - self.earlyTurn, symbol: move.symbol, label: move.label, place: move.place)
            self.early?.moves.append(move)
            self.run?.add(move)
        })
        early?.work = Task {
            var done = await before?.value ?? []
            if !Task.isCancelled, case .done = await work.carryOut() { done.append(command) }
            return done
        }
    }

    /// Hands over what was begun to whoever carries out the final words.
    func takeEarly() -> Early? {
        defer { early = nil }
        return early?.work == nil ? nil : early
    }

    /// The hold is over without a request: what was opened stays open, and the card says so.
    func leaveEarly() {
        guard let left = takeEarly(), let work = left.work else { return }
        let hold = earlyHold
        Task { [weak self] in
            _ = await work.value
            guard let self, hold == self.earlyHold, self.local == nil, self.early == nil, self.run?.isLive == true, self.state != .working else { return }
            self.run?.end(.done, "")
        }
    }

    func dropEarly() {
        earlyHold += 1
        early?.work?.cancel()
        early = nil
    }
}
