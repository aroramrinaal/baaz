// The text of "type hello" and "hello type karo", kept letter for letter. Text without quotes is taken
// only when it cannot be anything else: not a place to type in, not a second command, not "mat type karo".

import Foundation

enum TypedText {
    case none, unclear, text(String)

    static func read(_ words: [Word], of text: String, isCommand: ([Word]) -> Bool) -> TypedText {
        guard let found = find(words) else { return .none }
        guard let first = found.text.first, let last = found.text.last else { return .unclear }
        if found.text.count == 1, first.quoted { return .text(String(text[first.range])) }
        // "Likho" may ask for a poem as well as for these very letters, so it needs the quotes.
        guard found.idea == .type, !found.text.contains(where: \.quoted) else { return .unclear }
        guard !isCommand(found.text), !hints(found) else { return .unclear }
        // Up to the end of the line or the verb, so that a question mark or a full stop is typed too.
        let start = found.first ? found.verbEnd : first.range.lowerBound
        let end = found.first ? text.endIndex : found.verbStart
        let raw = text[start..<min(end, found.first ? limit(words, of: text) : end)].drop { $0.isWhitespace || (found.first && $0 == ":") }
        let typed = String(raw).trimmingCharacters(in: .whitespaces)
        return typed.isEmpty || typed.contains(where: \.isNewline) || last.range.isEmpty ? .unclear : .text(typed)
    }

    /// "Type hello …": nothing says where the text ends.
    static func isOpenEnded(_ words: [Word]) -> Bool {
        find(words).map { $0.first && !($0.text.count == 1 && $0.text[0].quoted) } ?? false
    }

    static func isUnquotedBeforeVerb(_ words: [Word]) -> Bool {
        find(words).map { !$0.first && !$0.text.contains(where: \.quoted) } ?? false
    }

    private struct Found {
        let idea: Idea, text: [Word], first: Bool
        let verbStart: String.Index, verbEnd: String.Index
    }

    /// The verb first, with its karo, or the verb last.
    private static func find(_ words: [Word]) -> Found? {
        let words = withoutFrontCourtesy(words)
        if let verb = words.first, let idea = verb.idea, idea == .type || idea == .write {
            var next = 1
            while next < words.count, isHelping(words[next]) { next += 1 }
            return Found(idea: idea, text: Array(words[next...]), first: true, verbStart: verb.range.lowerBound, verbEnd: words[next - 1].range.upperBound)
        }
        var end = words.count
        while end > 0, Politeness.isInserted(words[end - 1]) || ["na", "ना"].contains(words[end - 1].plain) { end -= 1 }
        var place = end
        while place > 0, isHelping(words[place - 1]) { place -= 1 }
        guard place > 0, let idea = words[place - 1].idea, idea == .type || idea == .write else { return nil }
        guard place < end || (idea == .write && words[place - 1].tongue != .english) else { return nil }
        var text = Array(words[..<(place - 1)])
        // "'hello' ko type karo"
        if text.count == 2, text[0].quoted, text[1].idea == .particle { text.removeLast() }
        let verb = words[place - 1]
        return Found(idea: idea, text: text, first: false, verbStart: verb.range.lowerBound, verbEnd: verb.range.upperBound)
    }

    private static func isHelping(_ word: Word) -> Bool {
        !word.quoted && (Lexicon.doing.contains(word.plain) || Lexicon.giving.contains(word.plain))
    }

    private static func withoutFrontCourtesy(_ words: [Word]) -> [Word] {
        guard let verb = words.firstIndex(where: { $0.idea == .type || $0.idea == .write }), verb > 0 else { return words }
        return Politeness.strip(Array(words[..<verb])).isEmpty || isAsking(words[..<verb]) ? Array(words[verb...]) : words
    }

    private static func isAsking(_ words: ArraySlice<Word>) -> Bool {
        words.count >= 2 && ["can", "could", "would", "will"].contains(words.first!.plain) && words.dropFirst().first!.plain == "you"
            && words.dropFirst(2).allSatisfy(Politeness.isInserted)
    }

    /// Where a part ends that is followed by other parts.
    private static func limit(_ words: [Word], of text: String) -> String.Index {
        guard let last = words.last else { return text.endIndex }
        return text[last.range.upperBound...].firstIndex(where: \.isWhitespace) ?? text.endIndex
    }

    /// Signs that the words are not the text itself: where to type, whose name, or a ban on typing.
    private static func hints(_ found: Found) -> Bool {
        let words = found.text
        guard let first = words.first, let last = words.last else { return true }
        if words.contains(where: { places.contains($0.plain) }) { return true }
        if Lexicon.negating.contains(first.plain) || Lexicon.negating.contains(last.plain) { return true }
        if about.contains(first.plain) { return true }
        if words.count == 1, secrets.contains(first.plain) { return true }
        if found.first { return isHelping(last) }
        // "Mummy ko hello type karo" says who it is for.
        if words.contains(where: { ["ko", "को"].contains($0.plain) }) { return true }
        return last.idea == .particle || Politeness.isInserted(last) || Politeness.isInserted(first)
    }

    private static func plain(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Spelling.plain(String($0)) }) }
    /// "Password type karo" asks for the password, not for that word.
    private static let secrets = plain("password passcode pin otp username email address naam name पासवर्ड पिन ओटीपी ईमेल नाम पता")
    private static let places = plain("in into inside mein field box में")
    private static let about = plain("the a an my your his her their this that some something it here what whatever mera meri mere apna apni apne kuch yeh ye isko ise kaise kya kyun how मेरा मेरी मेरे अपना अपनी अपने कुछ यह ये इसे इसको कैसे क्या क्यों")
}
