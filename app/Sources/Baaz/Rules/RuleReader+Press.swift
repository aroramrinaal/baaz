// "Send button dabao", "Click Sign in", "डाउनलोड पर क्लिक करो", and keys: "enter dabao", "press cmd+t".
// Whether such a button exists is not known here; that takes a look at the screen.

import Foundation

extension RuleReader {
    func pressing(_ phrase: Phrase, from words: [Word], of text: String) -> Command? {
        guard let (idea, about, verbFirst) = phrase.verb(in: [.click, .press]), let first = about.first, let last = about.last else { return nil }
        if idea == .press, let keys = KeyWords.read(about, of: text) { return key(keys) }
        // Nothing but small words names no button: "yahan click karo", "click on this".
        guard about.contains(where: { $0.quoted || ![.this, .here, .one, .particle].contains($0.idea) }) else { return nil }
        if ["right", "double", "triple", "middle", "long"].contains(last.plain) || Lexicon.joining.contains(first.plain) { return nil }
        // "Click Save and close the tab": the piece with the click in it does not count.
        let others = verbFirst ? pieces(words).dropFirst() : pieces(words).dropLast()
        guard !others.contains(where: { commands(Array($0), of: text) != nil }) else { return nil }

        var name = about[...]
        if name.count > 1, name.first?.plain == "the" { name = name.dropFirst() }
        let full = String(text[name.first!.range.lowerBound..<last.range.upperBound])
        var kind: Target.Kind?
        if let found = Self.kinds[last.plain], !last.quoted {
            kind = found
            name = name.dropLast()
            while let word = name.last, !word.quoted, Self.ties.contains(word.plain) { name = name.dropLast() }
        }
        guard let from = name.first, let to = name.last else { return nil }
        let quoted = name.count == 1 && from.quoted
        let doubtful = !quoted && (name.count > 6 || name.contains { Self.doubts.contains($0.plain) || Lexicon.negating.contains($0.plain) || Lexicon.joining.contains($0.plain) || isOtherVerb($0) })
        return .press(Target(name: String(text[from.range.lowerBound..<to.range.upperBound]), full: full, kind: kind, exactOnly: doubtful))
    }

    private func key(_ keys: [String]) -> Command {
        keys == ["cmd", "q"] ? .quit(nil) : .key(keys)
    }

    /// "Safari kholo Send dabao" asks for two things without a joint.
    private func isOtherVerb(_ word: Word) -> Bool {
        word.tongue != .english && (word.idea.map(Idea.verbs.contains) ?? false) || (!word.quoted && Lexicon.doing.contains(word.plain))
    }

    private static func plain(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Spelling.plain(String($0)) }) }
    private static let ties = plain("wala wale wali waala waale ka ke ki वाला वाले वाली का के की")
    /// When, how often and which of many: a single press would be the wrong answer.
    private static let doubts = plain("if when unless until after before then later every each all both twice times everything agar jab tab baad pehle har sab sabhi dono baar baje minute second kal अगर जब तब बाद पहले हर सब सभी दोनों बार बजे मिनट कल")
    private static let kinds: [String: Target.Kind] = [
        "button": .button, "बटन": .button, "link": .link, "लिंक": .link, "icon": .icon, "आइकन": .icon, "tab": .tab, "टैब": .tab,
        "checkbox": .checkbox, "चेकबॉक्स": .checkbox, "menu": .menu, "मेनू": .menu, "option": .option, "ऑप्शन": .option, "विकल्प": .option,
        "field": .field, "box": .field,
    ]
}
