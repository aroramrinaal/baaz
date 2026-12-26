// The language a request was made in, so that the outcome can be told in the same one.
// Hinglish is Hindi in Latin letters, with as much English in it as you like.

import Foundation

enum Tongue: String {
    case english, hinglish, hindi

    /// For the model, which otherwise answers English in Hinglish.
    var name: String {
        switch self {
        case .english: "English"
        case .hinglish: "Hinglish, that is Hindi in Latin letters"
        case .hindi: "Hindi, in Devanagari"
        }
    }

    /// Judged by the words that carry the command; a name or a text to type can be in any language.
    static func of(_ words: [Word], in text: String) -> Tongue {
        let spoken = words.compactMap(\.tongue)
        if spoken.contains(.hindi) { return .hindi }
        if spoken.contains(.hinglish) { return .hinglish }
        return spoken.isEmpty && Spelling.isDevanagari(text) ? .hindi : .english
    }

    /// For a whole sentence that the rules did not take. One Hinglish word may be an English one by
    /// chance ("main", "to"), so only words that are nothing else count.
    static func guess(_ text: String) -> Tongue {
        if Spelling.isDevanagari(text) { return .hindi }
        let words = Spelling.words(text)
        let known = words.contains { common.contains($0) || Lexicon.look(up: $0)?.tongue == .hinglish && !ambiguous.contains($0) }
        return known ? .hinglish : .english
    }

    private static let common = Set("karo kardo karna karke kar hai hain hoon tha thi mujhe mera meri mere uska uski aap tum yeh woh wala wali wale ko ka ki ke mein aur bhejo bhej bhejna batao bata dikhao dikha hatao mitao kharido dhoondo kya kaise kahan kab kyun nahi nahin abhi phir liye saath thoda".split(separator: " ").map(String.init))
    private static let ambiguous: Set<String> = ["is", "ant", "band", "main", "me", "par", "pe", "se", "sa", "bas", "bana", "sab", "tap", "all", "ja"]
}
