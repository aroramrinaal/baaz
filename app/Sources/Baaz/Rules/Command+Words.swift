// A command in short fixed words, for the `Baaz rules` mode and its list of sentences.

import Foundation

extension Command: CustomStringConvertible {
    var description: String {
        switch self {
        case .open(let app): "open \(app.name)"
        case .quit(let app): "quit \(app?.name ?? "the app in front")"
        case .scroll(let scroll): scroll.way == .top || scroll.way == .bottom ? "scroll to \(scroll.way.rawValue)" : "scroll \(scroll.way.rawValue) \(scroll.amount.rawValue)"
        case .shortcut(let shortcut): shortcut.rawValue
        case .closeWindow: "closeWindow"
        case .findText(let text): "find “\(text)”"
        case .key(let keys): "key \(keys.joined(separator: "+"))"
        case .type(let text): "type “\(text)”"
        case .visit(let url, let browser): "visit \(url.absoluteString)" + (browser.map { " in \($0.name)" } ?? "")
        case .search(let query): "search “\(query)”"
        case .press(let target): "press “\(target.name)”" + (target.kind.map { " (\($0.rawValue))" } ?? "") + (target.exactOnly ? " only if named exactly so" : "")
        case .stop: "stop"
        }
    }
}
