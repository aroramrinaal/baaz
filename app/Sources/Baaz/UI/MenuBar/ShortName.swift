// An app's name as people say it, for where there is little room: "Google Chrome" is Chrome. A name that is still too
// long loses its last words rather than half of one; only a single long word is cut, with an ellipsis, when drawn.

import AppKit

enum ShortName {
    private static let makers = ["Google ", "Microsoft ", "Adobe ", "Apple ", "System "]
    private static let known = ["Visual Studio Code": "VS Code", "Activity Monitor": "Activity", "QuickTime Player": "QuickTime", "zoom.us": "Zoom"]
    private static let joints = CharacterSet(charactersIn: "-–—:|&+,").union(.whitespaces)

    /// Empty when the app has no name to show.
    static func of(_ name: String, within width: CGFloat = IconStyle.nameWidth) -> String {
        var name = plain(name)
        if let short = known[name] { return short }
        if let maker = makers.first(where: name.hasPrefix), name.count > maker.count + 1 { name.removeFirst(maker.count) }
        var words = name.split(separator: " ").map(String.init)
        while words.count > 1, long(words.joined(separator: " ")) > width { words.removeLast() }
        return words.joined(separator: " ").trimmingCharacters(in: joints)
    }

    /// On one line, without ".app" and without what stands in brackets: "Teams (work or school)".
    private static func plain(_ name: String) -> String {
        var name = name.replacingOccurrences(of: "\\s*[(\\[].*?[)\\]]", with: "", options: .regularExpression)
        if name.lowercased().hasSuffix(".app") { name.removeLast(4) }
        return name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private static func long(_ text: String) -> CGFloat { (text as NSString).size(withAttributes: [.font: IconStyle.letters]).width }
}
