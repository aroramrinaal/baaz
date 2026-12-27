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
        case .tab(let name, let close): (close ? "close tab" : "tab") + " “\(name)”"
        case .findText(let text): "find “\(text)”"
        case .key(let keys): "key \(keys.joined(separator: "+"))"
        case .type(let text): "type “\(text)”"
        case .visit(let url, let browser): "visit \(url.absoluteString)" + (browser.map { " in \($0.name)" } ?? "")
        case .search(let query): "search “\(query)”"
        case .press(let target): "press “\(target.name)”" + (target.kind.map { " (\($0.rawValue))" } ?? "") + (target.exactOnly ? " only if named exactly so" : "")
        case .sound(let sound):
            switch sound {
            case .up(let amount): "volume up \(amount.rawValue)"
            case .down(let amount): "volume down \(amount.rawValue)"
            case .level(let level): "volume \(level)"
            case .mute(let sure): sure ? "mute" : "mute, unless in a call"
            case .unmute(let sure): sure ? "unmute" : "unmute, unless in a call"
            }
        case .brightness(let up, let amount): "brightness \(up ? "up" : "down") \(amount.rawValue)"
        case .media(let media): "media \(media.rawValue)"
        case .screenshot: "screenshot"
        case .fullScreen(let on): on ? "full screen" : "leave full screen"
        case .again: "again"
        case .keepScrolling: "keep scrolling"
        case .stop: "stop"
        }
    }
}
