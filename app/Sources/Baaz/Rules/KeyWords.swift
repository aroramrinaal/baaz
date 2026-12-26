// Keys as people name them: "enter", "cmd+shift+t", "control C", "down arrow", "एंटर".
// The result is in the names Hands knows. Delete and Home are also buttons, so they need the word "key".

import Foundation

enum KeyWords {
    static func read(_ words: [Word], of text: String) -> [String]? {
        guard !words.isEmpty, !words.contains(where: \.quoted) else { return nil }
        var names = words.flatMap { pieces($0, of: text) }
        var named = false
        if names.count > 1, ["key", "की", "कुंजी"].contains(names.last) { names.removeLast(); named = true }
        if names.count > 1, ["button", "बटन"].contains(names.last) {
            names.removeLast()
            guard names.count == 1, let key = plainKeys[names[0]], ["return", "escape", "space", "tab"].contains(key) else { return nil }
        }
        if names.first == "the" { names.removeFirst() }
        var held: [String] = []
        while let first = names.first, let modifier = modifiers[first] {
            guard !held.contains(modifier) else { return nil }
            held.append(modifier)
            names.removeFirst()
        }
        let name = names.joined(separator: " ")
        if let key = plainKeys[name] ?? function(name) { return held + [key] }
        if let key = buttonLike[name], named || !held.isEmpty { return held + [key] }
        guard name.count == 1, name.first!.isASCII, name.first!.isLetter || name.first!.isNumber || (!held.isEmpty && name.first!.isPunctuation) else { return nil }
        return held + [name]
    }

    private static func pieces(_ word: Word, of text: String) -> [String] {
        var spread = ""
        for letter in word.plain { spread += signs[letter].map { " \($0) " } ?? String(letter) }
        return spread.split { $0 == " " || $0 == "+" }.flatMap { piece -> [String] in
            let parts = piece.split(separator: "-").map(String.init)
            return parts.count > 1 && modifiers[parts[0]] != nil ? parts : [String(piece)]
        }
    }

    private static func function(_ name: String) -> String? {
        guard name.first == "f", let number = Int(name.dropFirst()), (1...19).contains(number) else { return nil }
        return "f\(number)"
    }

    private static let signs: [Character: String] = ["⌘": "cmd", "⇧": "shift", "⌥": "alt", "⌃": "ctrl"]
    private static func table(_ list: [String: String]) -> [String: String] {
        var all: [String: String] = [:]
        for (key, names) in list { for name in names.split(separator: ",") { all[Spelling.plain(name.trimmingCharacters(in: .whitespaces))] = key } }
        return all
    }
    private static let modifiers = table([
        "cmd": "cmd, command, कमांड, कमान्ड", "ctrl": "ctrl, control, कंट्रोल", "alt": "alt, option, ऑल्ट, ऑप्शन", "shift": "shift, शिफ्ट",
    ])
    private static let plainKeys = table([
        "return": "enter, return, एंटर, इंटर, रिटर्न", "escape": "esc, escape, एस्केप", "tab": "tab, टैब", "space": "space, spacebar, space bar, स्पेस, स्पेसबार",
        "backspace": "backspace, back space, बैकस्पेस", "up": "up arrow, arrow up", "down": "down arrow, arrow down",
        "left": "left arrow, arrow left", "right": "right arrow, arrow right",
    ])
    private static let buttonLike = table([
        "backspace": "delete, डिलीट", "home": "home, होम", "end": "end", "pageup": "page up, pageup", "pagedown": "page down, pagedown",
        "up": "up", "down": "down", "left": "left", "right": "right",
    ])
}
