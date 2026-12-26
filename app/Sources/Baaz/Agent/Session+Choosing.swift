// Choosing a file in Finder. Rows of a list can be told to be chosen; icons cannot, so they get a click, and
// where something lies over them their name is typed, which is Finder's own way.

import Foundation

extension Session {
    func choose(_ file: Control, in pid: pid_t, act: Int, through gate: Gate, ticket: Int) async -> Gate.Outcome {
        let owner = file.owner ?? pid
        let told = await gate.pass(Reach.shared.choosing(file, in: pid), at: file.center, act: act, ticket: ticket)
        guard case .skipped = told else { return told }
        gate.forgive()
        guard let point = await Reach.shared.whereabouts(of: file, in: pid) else { return .skipped("“\(file.title)” is not there any more") }
        if await Reach.shared.ask({ !PlaceReader.isCovered(point, for: owner) }), let click = hands.aim("click", at: point) {
            return await gate.pass(click, act: act, ticket: ticket)
        }
        if let trouble = await Opener.open("Finder") { return .skipped(trouble) }
        // Up to the first blank, which would open a preview; from there Tab goes on by name.
        let start = String(file.title.prefix { !$0.isWhitespace })
        let typed = await gate.pass(.text(start), act: act, ticket: ticket)
        guard case .done = typed else { return typed }
        try? await Task.sleep(for: .milliseconds(250))
        for _ in 0..<30 where !Task.isCancelled {
            if await Reach.shared.ask({ Reach.isChosen(file) }) { return typed }
            let moved = await gate.pass(.event("key", ["tab"], []), act: act, ticket: ticket)  // the next one by name
            guard case .done = moved else { return moved }
            try? await Task.sleep(for: .milliseconds(40))
        }
        return .skipped("“\(file.title)” lies under another window and could not be chosen")
    }
}
