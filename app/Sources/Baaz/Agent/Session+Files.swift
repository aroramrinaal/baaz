// save! and pick!, step by step: the name, the folder, the button. Every key and the button go through the
// gate, and what the dialog then asks, such as whether to replace a file, is left to the model and the user.

import ApplicationServices
import Foundation

extension Session {
    static func fileProblem(_ name: String, _ given: [String]) -> String? {
        if name == "save" { return (1...2).contains(given.count) && !given[0].isEmpty ? nil : "save takes a name and a folder: save!\"shop\",\"~/Desktop/lists\"" }
        return given.count == 1 && given[0].contains("/") ? nil : "pick takes the whole path of a file: pick!\"~/Desktop/photo.png\""
    }

    func file(_ name: String, _ given: [String], act: Int, through gate: Gate, ticket: Int, _ end: (Gate.Outcome, String?) -> Void) async {
        /// Nil when it went well.
        func go(_ steps: [Step]) async -> Gate.Outcome? {
            for step in steps {
                let outcome = await gate.pass(step, act: act, ticket: ticket)
                guard case .done = outcome else { return outcome }
                try? await Task.sleep(for: .milliseconds(60))
            }
            return nil
        }
        let isSaving = name == "save"
        var panel = await Reach.shared.ask { FilePanel.open() }
        if panel == nil {
            if let bad = await go([.event("key", isSaving ? ["cmd", "s"] : ["cmd", "o"], [])]) { return end(bad, nil) }
            _ = await FilePanel.wait(atMost: 2000) { FilePanel.open()?.button != nil }
            panel = await Reach.shared.ask { FilePanel.open() }
        }
        guard let panel, panel.button != nil else {
            return end(.done(Clock.ms()), isSaving ? "No save dialog came up: the file already has a name and a place and was saved there. To save it elsewhere choose Duplicate, Save As or Export from the File menu first." : "No open dialog came up.")
        }
        if isSaving, let field = panel.name {
            await Reach.shared.ask { FilePanel.focus(field) }
            guard await FilePanel.wait(atMost: 800, until: { FilePanel.hasKeyboard(FilePanel.nameField) }) else { return end(.skipped("the name in the dialog cannot be written"), nil) }
            if let bad = await go([.event("key", ["cmd", "a"], []), .text(given[0])]) { return end(bad, nil) }
        }
        if let path = (isSaving ? given.dropFirst().first : given[0]).map(HomePath.fixed), !path.isEmpty {
            if let bad = await go([.event("key", ["cmd", "shift", "g"], [])]) { return end(bad, nil) }
            guard await FilePanel.wait(atMost: 1500, until: { FilePanel.hasKeyboard(FilePanel.pathField) }) else { return end(.skipped("the field for the path did not open; look at the dialog"), nil) }
            if let bad = await go([.event("key", ["cmd", "a"], []), .text(path)]) { return end(bad, nil) }
            try? await Task.sleep(for: .milliseconds(350))  // it looks the path up
            if let bad = await go([.event("key", ["return"], [])]) { return end(bad, nil) }
            guard await FilePanel.wait(atMost: 1500, until: { !FilePanel.hasKeyboard(FilePanel.pathField) }) else {
                _ = await go([.event("key", ["escape"], [])])
                return end(.skipped("there is no \(path) on this Mac"), nil)
            }
            try? await Task.sleep(for: .milliseconds(350))
        }
        let now = await Reach.shared.ask { FilePanel.open() }
        // Choosing a file by its path may already have opened it.
        guard let press = now?.button else { return end(.done(Clock.ms()), "The dialog has closed.") }
        let pressing = Gate.Direct(place: { await Reach.shared.ask { PlaceReader.of(press) } }, press: { await Reach.shared.ask { [.success, .cannotComplete].contains(AXUIElementPerformAction(press, "AXPress" as CFString)) } })
        let outcome = await gate.pass(pressing, at: .zero, act: act, ticket: ticket)
        guard case .done = outcome else { return end(outcome, nil) }
        let isGone = await FilePanel.wait(atMost: 2500) { FilePanel.open() == nil }
        end(outcome, isGone ? (isSaving ? "Saved as “\(given[0])”\(given.count > 1 ? " in \(given[1])" : "")." : "The file was opened.") : "The dialog is still open; it may be asking something, so look at it.")
    }
}
