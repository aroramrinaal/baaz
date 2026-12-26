// "youtube.com kholo", "go to example.com in Chrome", and "find price on this page".

import Foundation

extension RuleReader {
    func visiting(_ phrase: Phrase, of text: String) -> Command? {
        if phrase.words.count == 1, let url = WebAddress.read(phrase.words, of: text) { return .visit(url, browser: nil) }
        guard let (_, about, _) = phrase.verb(in: [.open, .go, .visit]) else { return nil }
        if let url = address(about, of: text) { return .visit(url, browser: nil) }
        // "example.com in Chrome" and "Chrome mein example.com"
        for (place, word) in about.enumerated() where place > 0 && place < about.count - 1 {
            let before = Array(about[..<place]), after = Array(about[(place + 1)...])
            if word.plain == "in", let url = address(before, of: text), let app = browser(after) { return .visit(url, browser: app) }
            if ["mein", "me", "में"].contains(word.plain), let app = browser(before), let url = address(after, of: text) { return .visit(url, browser: app) }
        }
        return nil
    }

    /// An address, or a site by its name unless an app is called that.
    private func address(_ words: [Word], of text: String) -> URL? {
        WebAddress.read(words, of: text) ?? (app(words, sure: true) == nil ? WebSites.find(words) : nil)
    }

    private func browser(_ words: [Word]) -> MacApp? {
        app(words, sure: true).flatMap { AppHabits.isBrowser($0.id) ? $0 : nil }
    }

    /// Only with "page" in it: "find a hotel" is not about the page.
    func finding(_ phrase: Phrase, of text: String) -> Command? {
        guard let (_, about, first) = phrase.verb(in: [.find]) else { return nil }
        let sought: ArraySlice<Word>
        if first {
            var rest = about[...]
            guard rest.last?.idea == .page else { return nil }
            rest = rest.dropLast()
            if rest.last?.idea == .this { rest = rest.dropLast() }
            guard let on = rest.last, ["on", "in"].contains(on.plain) else { return nil }
            sought = rest.dropLast()
        } else {
            var rest = about[...]
            if rest.first?.idea == .this { rest = rest.dropFirst() }
            guard rest.first?.idea == .page, rest.dropFirst().first?.idea == .particle else { return nil }
            sought = rest.dropFirst(2)
        }
        guard let from = sought.first, let to = sought.last, sought.count <= 6, Joint.all(in: Array(sought)).isEmpty else { return nil }
        guard from.quoted || !sought.contains(where: { Lexicon.negating.contains($0.plain) }) else { return nil }
        return .findText(String(text[from.range.lowerBound..<to.range.upperBound]))
    }
}
