// folder!"archive" and into!#20,#13: a new folder, and a file moved into a folder, each in one step and looked
// at afterwards. With copy and paste the model took ⌘V for ⌥⌘V, and a copy looks like a move.

import Foundation

extension Session {
    static func folderProblem(_ name: String, _ given: [String]) -> String? {
        if name == "folder" { return given.count == 1 && !given[0].isEmpty ? nil : "folder takes the name of the new folder" }
        return given.count >= 2 && given.allSatisfy { Numbers.read($0) != nil } ? nil : "into takes the numbers of the files and last the number of the folder: into!#20,#13"
    }

    /// Nil when every step was carried out.
    private func go(_ steps: [Step], act: Int, through gate: Gate, ticket: Int) async -> Gate.Outcome? {
        for step in steps {
            let outcome = await gate.pass(step, act: act, ticket: ticket)
            guard case .done = outcome else { return outcome }
            try? await Task.sleep(for: .milliseconds(80))
        }
        return nil
    }

    func folder(_ name: String, act: Int, on list: Listing?, through gate: Gate, ticket: Int, _ end: (Gate.Outcome, String?) -> Void) async {
        guard list?.isFinder == true else { return end(.skipped("open the place for it in Finder first"), nil) }
        if let bad = await go([.event("key", ["cmd", "shift", "n"], [])], act: act, through: gate, ticket: ticket) { return end(bad, nil) }
        guard await Renaming.isOpen() else { return end(.skipped("no folder can be made in this place"), nil) }
        if let bad = await go([.text(name), .event("key", ["return"], [])], act: act, through: gate, ticket: ticket) { return end(bad, nil) }
        let isThere = await Renaming.exists(name, among: "")
        end(.done(Clock.ms()), isThere ? "The new folder “\(name)” is there." : "A folder was made, but “\(name)” does not show yet; look at the screen.")
    }

    func into(_ given: [String], act: Int, on list: Listing?, through gate: Gate, ticket: Int, _ end: (Gate.Outcome, String?) -> Void) async {
        let all = given.compactMap(Numbers.read).compactMap { list?.control($0) }
        guard let list, all.count == given.count, all.allSatisfy({ Renaming.isFile($0, in: list.pid) }), let folder = all.last else { return end(.skipped("into takes numbers of files and of a folder from the newest list"), nil) }
        var moved: [String] = []
        for file in all.dropLast() {
            let chosen = await choose(file, in: list.pid, act: act, through: gate, ticket: ticket)
            guard case .done = chosen else { return end(chosen, nil) }
            let before = Clipboard.count
            if let bad = await go([.event("key", ["cmd", "c"], [])], act: act, through: gate, ticket: ticket) { return end(bad, nil) }
            guard await Clipboard.changed(since: before) else { return end(.skipped("“\(file.title)” could not be taken"), nil) }
            let windows = await Reach.shared.ask { FinderWindow.count() }
            let opened = await openFile(folder, in: list.pid, act: act, through: gate, ticket: ticket)
            guard case .done = opened else { return end(opened, nil) }
            guard await Renaming.isInside(folder.title) else { return end(.skipped("the folder “\(folder.title)” did not open; is it a folder?"), nil) }
            if let bad = await go([.event("key", ["cmd", "alt", "v"], [])], act: act, through: gate, ticket: ticket) { return end(bad, nil) }
            guard await Renaming.exists(file.title, among: "") else {
                return end(.done(Clock.ms()), "“\(file.title)” does not show in “\(folder.title)” yet; Finder may be asking something, so look at the screen.")
            }
            moved.append(file.title)
            // Back to where it came from: another window that opened for the folder is closed again.
            let isNew = await Reach.shared.ask { FinderWindow.count() } > windows
            if let bad = await go([.event("key", isNew ? ["cmd", "w"] : ["cmd", "["], [])], act: act, through: gate, ticket: ticket) { return end(bad, nil) }
            try? await Task.sleep(for: .milliseconds(300))
        }
        end(.done(Clock.ms()), "Moved into “\(folder.title)”: \(moved.map { "“\($0)”" }.joined(separator: ", ")).")
    }
}
