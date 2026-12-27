// Turns the agent's actions into words for people: «key!cmd,space» becomes "Press ⌘ Space".
// Waiting, drawing upkeep and endings are not moves, so they give nil.

import Foundation

enum Narrator {
    static func move(_ ril: String, number: Int, in app: String = "", calling name: (Int) -> String? = { _ in nil }) -> Move? {
        var reader = RilReader()
        var typed = "", events: [(name: String, arguments: [String])] = []
        for step in reader.feed(Substring(ril)) {
            switch step {
            case .text(let piece): typed += piece
            case .event(let name, let arguments, _): events.append((name, arguments))
            case .bad: break
            }
        }
        if !typed.isEmpty { return Move(id: number, symbol: "character.cursor.ibeam", label: "Type “\(short(typed))”", place: app) }
        if let rename = events.first, rename.name == "rename" { return Move(id: number, symbol: "pencil", label: "Rename to “\(short(rename.arguments.last ?? ""))”", place: app) }
        if let part = events.first, part.name == "replace" { return Move(id: number, symbol: "pencil", label: "Change “\(short(part.arguments.dropFirst().first ?? ""))”", place: app) }
        if let fill = events.first, fill.name == "fill" { return Move(id: number, symbol: "character.cursor.ibeam", label: "Type “\(short(fill.arguments.last ?? ""))”", place: app) }
        guard let event = events.first, let (symbol, label) = words(event.name, event.arguments) else { return nil }
        let thing = event.arguments.lazy.compactMap(Numbers.read).first.flatMap(name).map { " “\(short($0))”" } ?? ""
        return Move(id: number, symbol: symbol, label: label + thing, place: app)
    }

    /// Before it says that it is done, Baaz looks whether it is.
    static func secondLook(_ number: Int) -> Move { Move(id: 1_000_000 + number, symbol: "checkmark.circle", label: "Check the result") }

    private static func words(_ name: String, _ arguments: [String]) -> (symbol: String, label: String)? {
        switch name {
        case "click": ("cursorarrow.click", "Click")
        case "double": ("cursorarrow.click.2", "Double-click")
        case "triple": ("cursorarrow.click.2", "Triple-click")
        case "right": ("contextualmenu.and.cursorarrow", "Right-click")
        case "middle": ("cursorarrow.click", "Middle-click")
        case "move": ("cursorarrow.motionlines", "Move")
        case "drag", "mousedown", "mouseup": ("hand.draw", "Drag")
        case "scroll": scroll(arguments)
        case "key": ("keyboard", "Press " + keys(arguments))
        case "keydown": ("keyboard", "Hold " + keys(arguments))
        case "keyup": ("keyboard", "Let go")
        case "open": ("arrow.up.forward.app", "Open " + short(URL(string: arguments.first ?? "")?.host() ?? arguments.first ?? ""))
        case "quit": ("xmark.app", "Quit " + app(arguments))
        case "hide": ("eye.slash", "Hide " + app(arguments))
        case "close" where Numbers.read(arguments.first ?? "") != nil: ("xmark.rectangle", arguments.count > 1 ? "Close \(arguments.count) tabs" : "Close")
        case "close": ("xmark.rectangle", "Close the window")
        case "read": ("text.page", "Read the page")
        case "find": ("text.page.badge.magnifyingglass", "Find “\(short(arguments.first ?? ""))”")
        case "minimize": ("arrow.down.right.and.arrow.up.left", "Minimize the window")
        case "window": ("macwindow", "Go to “\(short(arguments.last ?? ""))”")
        case "copy": ("doc.on.clipboard", "Copy “\(short(arguments.first ?? ""))”")
        case "select": ("text.cursor", "Select “\(short(arguments.last ?? ""))”")
        case "save": ("square.and.arrow.down", "Save as “\(short(arguments.first ?? ""))”")
        case "pick": ("folder", "Choose “\(short(arguments.first?.split(separator: "/").last.map(String.init) ?? ""))”")
        case "choose": ("filemenu.and.selection", "Choose “\(short(arguments.last ?? ""))”")
        case "folder": ("folder.badge.plus", "Make a folder “\(short(arguments.first ?? ""))”")
        case "into": ("folder", "Move it into the folder")
        case "jump": arguments.first == "top" ? ("arrow.up.to.line", "Go to the top") : ("arrow.down.to.line", "Go to the end")
        case "menu": ("filemenu.and.selection", "Choose “\(short(arguments.first?.split(separator: ">").last.map(String.init) ?? ""))”")
        case "remind": ("checklist", "Add reminder “\(short(arguments.first ?? ""))”")
        case "event": ("calendar.badge.plus", "Add event “\(short(arguments.first ?? ""))”")
        case "agenda": ("calendar", "Look in your agenda")
        case "change": ("calendar.badge.clock", "Change the \(short(arguments.dropFirst().first ?? "entry"))")
        case "remove": ("calendar.badge.minus", "Delete it")
        case "point", "arrow": ("hand.point.up.left", "Point")
        case "mark": ("circle.dashed", "Circle")
        case "note": ("note.text", "Leave a note")
        default: nil
        }
    }

    /// A number means nothing to people.
    private static func app(_ arguments: [String]) -> String {
        let what = arguments.first ?? ""
        guard let match = what.wholeMatch(of: #/[Aa](\d+)/#) else { return short(what) }
        return AppList.shared.now().first { "\($0.number)" == match.1 }.map(\.name) ?? "the app"
    }

    private static func scroll(_ arguments: [String]) -> (symbol: String, label: String) {
        let down = (arguments.first.flatMap(Double.init) ?? 0) < 0
        return down ? ("arrow.down", "Scroll down") : ("arrow.up", "Scroll up")
    }

    private static let signs = [
        "cmd": "⌘", "command": "⌘", "super": "⌘", "meta": "⌘", "win": "⌘",
        "shift": "⇧", "alt": "⌥", "option": "⌥", "ctrl": "⌃", "control": "⌃",
        "return": "Return", "enter": "Return", "esc": "Esc", "escape": "Esc", "space": "Space", "tab": "Tab",
        "backspace": "⌫", "delete": "⌦", "left": "←", "right": "→", "up": "↑", "down": "↓",
    ]

    static func keys(_ names: [String]) -> String {
        names.map { signs[$0.lowercased()] ?? ($0.count == 1 ? $0.uppercased() : $0.capitalized) }.joined(separator: " ")
    }

    static func short(_ text: String) -> String {
        let line = text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
        return line.count > 22 ? line.prefix(21) + "…" : line
    }
}
