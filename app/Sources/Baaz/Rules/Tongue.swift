// The language a request was made in, so that the outcome can be told in the same one.
// Hinglish is Hindi in Latin letters, with as much English in it as you like.

import Foundation

enum Tongue: String {
    case english, hinglish, hindi

    /// Judged by the words that carry the command; a name or a text to type can be in any language.
    static func of(_ words: [Word], in text: String) -> Tongue {
        let spoken = words.compactMap(\.tongue)
        if spoken.contains(.hindi) { return .hindi }
        if spoken.contains(.hinglish) { return .hinglish }
        return spoken.isEmpty && Spelling.isDevanagari(text) ? .hindi : .english
    }
}
