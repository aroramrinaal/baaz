// "Close the Wikipedia tab", "switch to the second tab", "Gmail waala tab kholo". Which tab that is takes a look at the
// browser; see TabMatch. Several at once, "all" and "the other one" are for the model.

import Foundation

extension RuleReader {
    func tabbing(_ phrase: Phrase, of text: String) -> Command? {
        guard let (idea, about, _) = phrase.verb(in: [.close, .open, .go, .change]), about.last?.idea == .tab, about.last?.quoted == false else { return nil }
        var name = about.dropLast()
        while let last = name.last, !last.quoted, Self.tabTies.contains(last.plain) { name = name.dropLast() }
        if name.count > 1, name.first?.plain == "the" { name = name.dropFirst() }
        guard let from = name.first, let to = name.last, name.count <= 5, Joint.all(in: Array(name)).isEmpty,
              name.allSatisfy({ $0.quoted || $0.idea == nil && !Lexicon.negating.contains($0.plain) && !Self.notOneTab.contains($0.plain) }) else { return nil }
        return .tab(String(text[from.range.lowerBound..<to.range.upperBound]), close: idea == .close)
    }

    private static func plain(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Spelling.plain(String($0)) }) }
    private static let tabTies = plain("wala wale wali waala waale waali ka ke ki वाला वाले वाली का के की")
    private static let notOneTab = plain("all every each both other others two three four five do teen dono sab baaki baki right left duplicate empty my your दो तीन दोनों सब बाकी if agar when private incognito")
}
