// The whole steps that need no place on the screen, or find it by themselves: apps and windows, the
// clipboard, a new name for a file, and the end of a list.

import CoreGraphics
import Foundation

extension Session {
    static let wholeSteps = AppStep.names.union(["copy", "rename", "jump", "select", "replace", "save", "pick", "choose", "folder", "into"]).union(webSteps)

    static func problem(_ name: String, _ given: [String]) -> String? {
        switch name {
        case "copy": given.count == 1 && !given[0].isEmpty ? nil : "copy takes the text to put on the clipboard, in quotes"
        case "rename": given.count == 2 && Numbers.read(given[0]) != nil && !given[1].isEmpty ? nil : "rename takes the number of a file and its new name: rename!#12,\"new name\""
        case "select": given.count == 2 && Numbers.read(given[0]) != nil ? nil : "select takes the number of a text and words in it: select!#3,\"these words\""
        case "replace": given.count == 3 && Numbers.read(given[0]) != nil ? nil : "replace takes the number of a text, words that are in it, and what goes there instead: replace!#3,\"old words\",\"new words\""
        case "choose": given.count == 2 && Numbers.read(given[0]) != nil ? nil : "choose takes the number of a menu button and the entry in it: choose!#5,\"JPEG\""
        case "folder", "into": folderProblem(name, given)
        case "save", "pick": fileProblem(name, given)
        case "read": given.count <= 1 ? nil : "read takes nothing, or some words in quotes: read!\"ticket price\""
        case "find": given.count == 1 && !given[0].isEmpty ? nil : "find takes words that stand on the page, in quotes: find!\"Opening hours\""
        case "jump":
            ["top", "bottom"].contains(given.first ?? "") && (given.count == 1 || given.count == 2 && Numbers.read(given[1]) != nil || given.count == 3 && Double(given[1]) != nil && Double(given[2]) != nil)
                ? nil : "jump takes \"top\" or \"bottom\" and where: jump!\"bottom\",120,500"
        default: AppStep.problem(name, given)
        }
    }

    func whole(_ name: String, _ given: [String], act: Int, on list: Listing?, through gate: Gate, ticket: Int) async {
        let start = Clock.ms()
        func end(_ outcome: Gate.Outcome, _ words: String? = nil) {
            guard !Task.isCancelled, ticket == hands.ticket else { return }
            if let words { tell(act, words) }
            report(outcome, act: act, since: start, gate)
        }
        if name == "close", let tabs = Self.tabs(given, on: list) {
            let (outcome, words) = await closeTabs(tabs)
            return end(outcome, words)
        }
        if let problem = Self.problem(name, given) { return end(.skipped(problem)) }
        switch name {
        case "read", "find":
            guard let list else { return end(.skipped("there is no page in front")) }
            let (outcome, words) = await web(name, given, in: list.pid)
            end(outcome, words)
        case "copy": end(Clipboard.put(given[0]) ? .done(Clock.ms()) : .skipped("the clipboard did not take it"), "It is on the clipboard now.")
        case "jump":
            guard let point = await place(for: Array(given.dropFirst()), on: list) else { return end(.skipped("that place cannot be seen")) }
            let problem = await Reach.shared.ask { ScrollState.jump(toEnd: given[0] == "bottom", at: point) }
            end(problem.map { .skipped($0) } ?? .done(Clock.ms()))
        case "select", "replace": await select(given, act: act, on: list, through: gate, ticket: ticket, end)
        case "choose": await choose(given, act: act, on: list, through: gate, ticket: ticket, end)
        case "folder": await folder(given[0], act: act, on: list, through: gate, ticket: ticket, end)
        case "into": await into(given, act: act, on: list, through: gate, ticket: ticket, end)
        case "save", "pick": await file(name, given, act: act, through: gate, ticket: ticket, end)
        case "rename": await rename(given, act: act, on: list, through: gate, ticket: ticket, end)
        default:
            var answer = Question.Answer.yes
            let result = await AppStep.carryOut(name, given) { [ask] app in
                if gate.hasOrderToClose { return true }
                answer = await ask(Question(text: gate.say.mayQuit(app), yes: gate.say.yes, no: gate.say.no))
                return answer == .yes
            }
            switch result {
            case .told(let words): end(.done(Clock.ms()), words)
            case .trouble(let why): end(.skipped(why))
            case .refused: end(.refused(answer))
            }
        }
    }

    /// What is chosen is judged like a click on it; opening the menu does nothing yet.
    private func choose(_ given: [String], act: Int, on list: Listing?, through gate: Gate, ticket: Int, _ end: (Gate.Outcome, String?) -> Void) async {
        guard let number = Numbers.read(given[0]), let button = list?.control(number), Dropdown.roles.contains(button.role) else { return end(.skipped("that is not a menu button; for anything else use click!"), nil) }
        guard await Reach.shared.ask({ Dropdown.open(button.element) }) else { return end(.skipped("its menu did not open; click it and look"), nil) }
        switch await Reach.shared.ask({ Dropdown.find(given[1], in: button.element) }) {
        case .trouble(let why): end(.skipped(why), nil)
        case .entry(let entry):
            let outcome = await gate.pass(Reach.shared.direct(menu: entry), at: button.center, act: act, ticket: ticket)
            // While it closes, the menu still takes the next click for itself.
            for _ in 0..<12 where await Reach.shared.ask({ Dropdown.isOpen(button.element) }) { try? await Task.sleep(for: .milliseconds(50)) }
            try? await Task.sleep(for: .milliseconds(120))
            end(outcome, nil)
        }
    }

    /// Each part goes through the gate like any other step.
    private func rename(_ given: [String], act: Int, on list: Listing?, through gate: Gate, ticket: Int, _ end: (Gate.Outcome, String?) -> Void) async {
        guard let number = Numbers.read(given[0]), let list, let file = list.control(number), Renaming.isFile(file, in: list.pid) else { return end(.skipped("rename takes the number of a file in Finder or on the desktop"), nil) }
        let old = file.title, (text, isWhole) = Renaming.typed(given[1], for: old)
        // Escape first: a name that is still open would take what comes for itself.
        let escaped = await gate.pass(.event("key", ["escape"], []), act: act, ticket: ticket)
        guard case .done = escaped else { return end(escaped, nil) }
        let chosen = await choose(file, in: list.pid, act: act, through: gate, ticket: ticket)
        guard case .done = chosen else { return end(chosen, nil) }
        if let trouble = await Opener.open("Finder") { return end(.skipped(trouble), nil) }
        try? await Task.sleep(for: .milliseconds(300))
        let opened = await gate.pass(.event("key", ["return"], []), act: act, ticket: ticket)
        guard case .done = opened else { return end(opened, nil) }
        guard await Renaming.isOpen() else { return end(.skipped("Finder did not let the name be changed; look at the screen"), nil) }
        let writing: [Step] = (isWhole ? [.event("key", ["cmd", "a"], [])] : []) + [.text(text), .event("key", ["return"], [])]
        for step in writing {
            let outcome = await gate.pass(step, act: act, ticket: ticket)
            guard case .done = outcome else { return end(outcome, nil) }
            try? await Task.sleep(for: .milliseconds(80))
        }
        let isThere = await Renaming.exists(isWhole ? given[1] : text, among: file.layer)
        end(.done(Clock.ms()), isThere ? "“\(old)” has its new name now." : "The new name was typed, but does not show yet; Finder may be asking something, so look at the screen.")
    }

    /// The words are typed over like any other text, through the gate, so the app can undo it.
    private func select(_ given: [String], act: Int, on list: Listing?, through gate: Gate, ticket: Int, _ end: (Gate.Outcome, String?) -> Void) async {
        guard let number = Numbers.read(given[0]), let field = list?.control(number), field.isField, !field.isSecure else { return end(.skipped("that is not a text field; take its number from the newest list"), nil) }
        if let problem = await Reach.shared.ask({ TextPart.select(given[1], in: field.element) }) { return end(.skipped(problem), nil) }
        guard given.count == 3 else { return end(.done(Clock.ms()), "Just these words are selected now.") }
        let new = given[2].replacing(#/ ?⏎ ?/#) { _ in "\n" }
        let outcome = await gate.pass(new.isEmpty ? .event("key", ["backspace"], []) : .text(new), act: act, ticket: ticket)
        end(outcome, nil)
    }

    /// Where a jump goes: a number, a place, or the middle of the window.
    private func place(for given: [String], on list: Listing?) async -> CGPoint? {
        if given.count == 2 { return hands.places("move", given).first }
        if let number = given.first.flatMap(Numbers.read) {
            guard let list, let control = list.control(number) else { return nil }
            return await Reach.shared.whereabouts(of: control, in: list.pid)
        }
        guard let pid = list?.pid, let frame = await Reach.shared.windowFrame(of: pid) else { return nil }
        return CGPoint(x: frame.midX, y: frame.midY)
    }
}
