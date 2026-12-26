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
        let typed = await gate.pass(.text(file.title), act: act, ticket: ticket)
        guard case .done = typed else { return typed }
        for _ in 0..<10 {
            if await Reach.shared.ask({ Reach.isChosen(file) }) { return typed }
            try? await Task.sleep(for: .milliseconds(60))
        }
        return .skipped("“\(file.title)” lies under another window and could not be chosen")
    }
}
