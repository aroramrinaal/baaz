// A request cut into words, each knowing where it stood, so that names and texts to type can be taken
// from the original letter for letter. What stands in quotes is one word that means nothing to the rules.

import Foundation

struct Word {
    let range: Range<String.Index>
    /// The plain spelling, without the punctuation around it.
    let plain: String
    let quoted: Bool
    /// A comma or the end of a sentence comes after it.
    var pause = false
    var entry: Lexicon.Entry? { quoted ? nil : Lexicon.look(up: plain) }
    var idea: Idea? { entry?.idea }
    var tongue: Tongue? { entry?.tongue ?? (Lexicon.doing.contains(plain) && !quoted ? (Spelling.isDevanagari(plain) ? .hindi : .hinglish) : nil) }

    static func split(_ text: String) -> [Word] {
        var words: [Word] = []
        var at = text.startIndex
        while at < text.endIndex {
            if text[at].isWhitespace { at = text.index(after: at); continue }
            if let end = closingQuote(in: text, from: at) {
                let inside = text.index(after: at)..<end
                if !text[inside].allSatisfy(\.isWhitespace) {
                    words.append(Word(range: inside, plain: Spelling.plain(String(text[inside])), quoted: true))
                }
                at = text.index(after: end)
                continue
            }
            let end = text[at...].firstIndex(where: \.isWhitespace) ?? text.endIndex
            take(text, at..<end, into: &words)
            at = end
        }
        return words
    }

    private static func take(_ text: String, _ range: Range<String.Index>, into words: inout [Word]) {
        let piece = text[range]
        let pauses = piece.last.map { ",;.!।".contains($0) } ?? false
        guard let first = piece.firstIndex(where: { !around.contains($0) }), let last = piece.lastIndex(where: { !around.contains($0) }) else {
            if pauses, !words.isEmpty { words[words.count - 1].pause = true }
            return
        }
        let core = first..<text.index(after: last)
        words.append(Word(range: core, plain: Spelling.plain(String(text[core])), quoted: false, pause: pauses))
    }

    private static let around: Set<Character> = [".", ",", "!", "?", ";", ":", "।", "\"", "'", "(", ")", "…", "“", "”", "‘", "’"]
    private static let pairs: [Character: Character] = ["\"": "\"", "“": "”", "'": "'", "‘": "’", "«": "»"]

    /// A quote closes where a word ends, so the apostrophe in 'don't stop' does not close it.
    private static func closingQuote(in text: String, from start: String.Index) -> String.Index? {
        guard let close = pairs[text[start]] else { return nil }
        var at = text.index(after: start)
        while at < text.endIndex {
            let next = text.index(after: at)
            if text[at] == close, next == text.endIndex || text[next].isWhitespace || around.contains(text[next]) { return at }
            at = next
        }
        return nil
    }
}
