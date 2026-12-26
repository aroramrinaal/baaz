// Takes the courtesy off a request: "please", "zara", "can you … ?", "… sakte ho". Only from its ends,
// where it cannot be part of a name or of a text to type.

import Foundation

enum Politeness {
    /// `words` without the courtesy at both ends.
    static func strip(_ words: [Word]) -> [Word] {
        var rest = words[...]
        var asked = false
        if rest.count > 2, matches(rest.first, ["can", "could", "would", "will"]), matches(rest.dropFirst().first, ["you", "u"]) {
            rest = rest.dropFirst(2)
        } else if matches(rest.first, ["kya", "क्या"]) {
            rest = rest.dropFirst()
            if matches(rest.first, ["aap", "tum", "tu", "आप", "तुम", "तू"]) { rest = rest.dropFirst() }
            asked = true
        }
        while matches(rest.first, front) { rest = rest.dropFirst() }
        while matches(rest.last, end) { rest = rest.dropLast() }
        if rest.count > 2, matches(rest.last, ["ho", "hain", "hai", "हो", "हैं", "है"]), matches(rest.dropLast().last, able) {
            rest = rest.dropLast(2)
            asked = false
        }
        // "Kya Safari kholo" is no way to ask for something.
        if asked, !matches(rest.last, ["doge", "denge", "दोगे", "देंगे"]) { return words }
        // "Kholo na" asks nicely; "na kholo" forbids.
        if rest.count > 1, matches(rest.last, ["na", "ना"]), let before = rest.dropLast().last, isVerb(before) { rest = rest.dropLast() }
        return Array(rest)
    }

    /// A question is a request only when it is put as one.
    static func mayEndInQuestion(_ words: [Word]) -> Bool {
        if words.count > 2, matches(words.first, ["can", "could", "would", "will"]), matches(words.dropFirst().first, ["you", "u"]) { return true }
        return words.contains { matches($0, able) || matches($0, ["doge", "denge", "दोगे", "देंगे"]) }
    }

    /// Courtesy between a name and its verb, as in "Safari zara kholo".
    static func isInserted(_ word: Word) -> Bool { matches(word, inserted) }

    private static func matches(_ word: Word?, _ list: Set<String>) -> Bool { word.map { !$0.quoted && list.contains($0.plain) } ?? false }
    private static func isVerb(_ word: Word) -> Bool {
        !word.quoted && (Lexicon.doing.contains(word.plain) || Lexicon.giving.contains(word.plain) || (word.idea.map(Idea.verbs.contains) ?? false))
    }

    private static func plain(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Spelling.plain(String($0)) }) }
    private static let able = plain("sakte sakti sakta सकते सकती सकता")
    private static let inserted = plain("please plz pls zara jara kripya kripaya jaldi ज़रा प्लीज़ कृपया जल्दी")
    private static let front = inserted.union(plain("kindly hey baaz bhai yaar bhaiya ab abhi now बाज़ भाई यार अब अभी"))
    private static let end = inserted.union(plain("thanks thank you shukriya dhanyavaad dhanyavad baaz bhai yaar ji शुक्रिया धन्यवाद बाज़ भाई यार जी"))
}
