// A yes or no that Baaz needs before it goes on.

import Foundation

struct Question: Equatable, Identifiable {
    enum Answer { case yes, no, none }
    let id = UUID()
    let text: String, yes: String, no: String

    /// The answer when it is typed into the bar, or said, instead of clicked. "Haan haan" is one haan.
    static func read(_ text: String) -> Answer {
        let words = Spelling.words(text)
        let said = words.enumerated().filter { $0.offset == 0 || words[$0.offset - 1] != $0.element }.map(\.element).joined(separator: " ")
        if yeses.contains(said) { return .yes }
        return noes.contains(said) ? .no : .none
    }

    private static let yeses = Set(["yes", "y", "yeah", "yep", "ok", "okay", "sure", "do it", "haan", "han", "ha", "haan ji", "ji haan", "ji", "haan kar do", "kar do", "theek hai", "हाँ", "हां", "हा", "जी हाँ", "हाँ जी", "जी", "कर दो", "हाँ कर दो", "ठीक है"].map(Spelling.plain))
    private static let noes = Set(["no", "n", "nope", "don t", "do not", "nahi", "nahin", "nai", "na", "mat karo", "nahi karo", "rehne do", "नहीं", "ना", "मत करो", "नहीं करो", "रहने दो"].map(Spelling.plain))
}
