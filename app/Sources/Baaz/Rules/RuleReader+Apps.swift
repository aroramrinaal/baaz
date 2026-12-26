// "Safari kholo", "switch to Chrome", "Notes band karo": a verb and the name of an app that is installed.
// A name the index is not sure about is no match, since the wrong app would open.

import Foundation

extension RuleReader {
    func opening(_ phrase: Phrase) -> [Command]? {
        guard let (idea, found, first) = phrase.verb(in: [.open, .run, .go, .change]) else { return nil }
        // "Go to messages" and "music chalao" may be about the app in front, or about playing something.
        let sure = idea == .open
        var about = found
        if first, sure, about.first?.plain == "up" { about.removeFirst() }
        if first, let last = about.last, !last.quoted, Lexicon.doing.contains(last.plain) { about.removeLast() }
        if let app = app(about, sure: sure) { return [.open(app)] }
        let names = pieces(about)
        guard !names.isEmpty else { return nil }
        let all = names.map { app($0, sure: sure) }
        return all.contains(nil) ? nil : all.compactMap { $0.map(Command.open) }
    }

    func quitting(_ phrase: Phrase) -> Command? {
        guard let (_, about, _) = phrase.verb(in: [.close, .quit]), let app = app(about, sure: true) else { return nil }
        return .quit(app)
    }

    func app(_ words: [Word], sure: Bool) -> MacApp? {
        var words = words[...]
        if words.count > 1, words.first?.plain == "the" { words = words.dropFirst() }
        if words.count > 1, words.last?.idea == .app { words = words.dropLast() }
        guard !words.isEmpty, words.count <= 6 else { return nil }
        return apps.find(words.map(\.plain).joined(separator: " "), sure: sure)
    }
}
