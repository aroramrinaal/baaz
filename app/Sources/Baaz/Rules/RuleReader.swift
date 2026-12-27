// Reads a request with rules alone: no model, no network, nothing done. It answers only when the whole
// request is understood; for anything else it gives nil and the request goes to the model as it is.

import Foundation

struct RuleReader {
    let apps: AppIndex

    func read(_ request: String) -> Reading? {
        let words = Politeness.withoutOpening(Word.split(request))
        guard !words.isEmpty, let parts = parts(words, of: request).flatMap(placed) else { return nil }
        if parts.count > 1, parts.contains(where: { $0.command == .stop }) { return nil }
        if case .type = parts.last?.command {} else if request.trimmingCharacters(in: .whitespaces).hasSuffix("?"), !Politeness.mayEndInQuestion(words) { return nil }
        return Reading(request: request, parts: parts, tongue: Tongue.of(words, in: request))
    }

    /// The whole as one command, or else a command, a joint such as "aur", and more of the same.
    private func parts(_ words: [Word], of text: String) -> [Reading.Part]? {
        if let commands = commands(words, of: text) {
            return commands.map { Reading.Part(command: $0, start: words[0].range.lowerBound) }
        }
        for joint in Joint.all(in: words) {
            let left = Array(words[..<joint.end]), right = Array(words[joint.next...])
            guard let rest = parts(right, of: text), let first = commands(left, of: text) ?? bareBrowser(left, before: rest) else { continue }
            // Text to type may itself go on after an "and". Only quotes say where it ends.
            if TypedText.isOpenEnded(left) { return nil }
            if case .type = rest.first?.command, TypedText.isUnquotedBeforeVerb(right), !hasVerb(left) { return nil }
            return first.map { Reading.Part(command: $0, start: left[0].range.lowerBound) } + rest
        }
        return nil
    }

    /// "Chrome and search for lofi": the first word of a sentence is easily lost on the way.
    private func bareBrowser(_ words: [Word], before rest: [Reading.Part]) -> [Command]? {
        guard case .search = rest.first?.command, let app = app(Politeness.strip(words), sure: true), AppHabits.isBrowser(app.id) else { return nil }
        return [.open(app)]
    }

    /// One command, or several from one verb: "Safari aur Notes kholo".
    func commands(_ words: [Word], of text: String) -> [Command]? {
        switch TypedText.read(words, of: text, isCommand: { holdsCommand($0, of: text) }) {
        case .text(let typed): return [.type(typed)]
        case .unclear: return nil
        case .none: break
        }
        let phrase = Phrase(words)
        guard !phrase.words.isEmpty else { return nil }
        if let ideas = phrase.ideas, let command = ClosedRule.command(for: ideas, done: phrase.done) { return [command] }
        if let command = adjusting(words) ?? repeating(words) { return [command] }
        if let command = tabbing(phrase, of: text) { return [command] }
        if let command = visiting(phrase, of: text) ?? searching(phrase, of: text) ?? finding(phrase, of: text) ?? quitting(phrase) { return [command] }
        if let apps = opening(phrase) { return apps }
        return pressing(phrase, from: words, of: text).map { [$0] }
    }

    /// Whether words that could be one name or text hold a command next to an "and".
    func holdsCommand(_ words: [Word], of text: String) -> Bool {
        pieces(words).contains { commands($0, of: text) != nil }
    }

    /// The words cut at every joint.
    func pieces(_ words: [Word]) -> [[Word]] {
        let joints = Joint.all(in: words)
        guard !joints.isEmpty else { return [] }
        var all: [[Word]] = [], start = 0
        for joint in joints { all.append(Array(words[start..<joint.end])); start = joint.next }
        return all + [Array(words[start...])]
    }

    private func hasVerb(_ words: [Word]) -> Bool {
        let phrase = Phrase(words)
        return phrase.done || phrase.words.contains { $0.idea.map(Idea.verbs.contains) ?? false }
    }
}
