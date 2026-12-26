// One command's words with the courtesy off and the helping verbs folded in: "band kar do" is only
// "band", done. A karo that follows nothing it could belong to stays, and so keeps the phrase unknown.

import Foundation

struct Phrase {
    private(set) var words: [Word] = []
    /// A helping verb came along: "copy karo" rather than "copy".
    private(set) var done = false
    /// It came right at the end, which makes the last word the verb.
    private(set) var endsDone = false

    init(_ all: [Word]) {
        var helping = false
        for word in Politeness.strip(all) {
            let follows = helping || (words.last?.idea != nil)
            let afterVerb = helping || (words.last.map { $0.tongue != .english && ($0.idea.map(Idea.verbs.contains) ?? false) } ?? false)
                || (words.last?.idea == .stop && words.last?.tongue != .english)
            if !word.quoted, Lexicon.doing.contains(word.plain) && follows || Lexicon.giving.contains(word.plain) && afterVerb {
                helping = true
                done = true
            } else {
                helping = false
                words.append(word)
            }
        }
        endsDone = helping
    }

    private init(words: [Word]) { self.words = words }

    var ideas: [Idea]? {
        let ideas = words.map(\.idea)
        return ideas.contains(nil) ? nil : ideas.compactMap { $0 }
    }

    /// The verb and what it is about: "open Safari", "Safari kholo", "Safari par click karo".
    func verb(in verbs: Set<Idea>) -> (idea: Idea, about: [Word], first: Bool)? {
        if let head = words.first, let idea = head.idea, verbs.contains(idea) {
            return (idea, trimmed(Array(words.dropFirst()), first: true), true)
        }
        guard words.count > 1, let tail = words.last, let idea = tail.idea, verbs.contains(idea) else { return nil }
        // "Send click" is no sentence, but "Send click karo" and "Chrome open" are.
        guard endsDone || tail.tongue == .hinglish || Self.canEnd(tail) else { return nil }
        return (idea, trimmed(Array(words.dropLast()), first: false), false)
    }

    private static func canEnd(_ word: Word) -> Bool { word.idea == .open || (word.tongue == .hindi && Self.inflected(word)) }

    /// दबाओ is a command by itself; क्लिक needs a करो.
    private static func inflected(_ word: Word) -> Bool {
        !["क्लिक", "टैप", "टाइप", "प्रेस", "स्टार्ट", "स्विच", "बंद", "बन्द", "चालू", "शुरू", "क्विट", "एग्जिट", "क्लोज"].contains(word.plain)
    }

    /// Without the small words that tie it to the verb: "on Send", "Send ko".
    private func trimmed(_ about: [Word], first: Bool) -> [Word] {
        var rest = about[...]
        while let word = rest.last, Politeness.isInserted(word) || (!first && word.idea == .particle) { rest = rest.dropLast() }
        while first, let word = rest.first, word.idea == .particle || Politeness.isInserted(word) { rest = rest.dropFirst() }
        // "Open karo Safari" may still carry the ko: "kholo Safari ko".
        if first, rest.count > 1, let word = rest.last, word.idea == .particle, word.tongue != .english { rest = rest.dropLast() }
        return Array(rest)
    }
}
