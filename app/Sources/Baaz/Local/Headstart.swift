// What can be begun while the user is still talking: opening apps and sites, in the order they are said.
// Nothing else, because the words may still change and an app too many is soon forgotten; a message is not.
// It stops at the first part it does not understand, so nothing is done out of turn.

import Foundation

struct Headstart {
    let apps: AppIndex
    private(set) var begun: [Command] = []

    init(apps: AppIndex) { self.apps = apps }

    /// The next thing to begin, given all the words so far. The last part of them may still go on
    /// ("open Chrome" … "settings"), so it counts only when they have `settled` for a moment.
    mutating func next(_ words: String, settled: Bool) -> Command? {
        let words = Self.corrected(words), reader = RuleReader(apps: apps), all = Word.split(words)
        let pieces = Joint.all(in: all).isEmpty ? [all] : reader.pieces(all)
        var found: [Command] = []
        for (place, piece) in pieces.enumerated() {
            var piece = piece[...], isOver = place < pieces.count - 1
            // "Open Chrome and …": what comes next is not there yet.
            while let last = piece.last, !last.quoted, Lexicon.joining.contains(last.plain) { piece = piece.dropLast(); isOver = true }
            while let first = piece.first, !first.quoted, Self.filler.contains(first.plain) { piece = piece.dropFirst() }
            if piece.isEmpty { continue }
            guard isOver || settled, let commands = reader.commands(Array(piece), of: words), commands.allSatisfy(Self.isHarmless) else { break }
            found += commands
        }
        // The words may have been corrected since; then the rest waits for the final ones.
        guard found.count > begun.count, Array(found.prefix(begun.count)) == begun else { return nil }
        begun.append(found[begun.count])
        return begun.last
    }

    /// Live words are spelled as in English until the final ones come: "Chrome Colo or" is "Chrome kholo aur".
    private static func corrected(_ words: String) -> String {
        words.replacing(#/\b(colo|holo|kolo|cholo|khulo|kolo)\b/#.ignoresCase(), with: "kholo").replacing(#/\bkholo,? (or|our)\b/#.ignoresCase(), with: "kholo aur")
    }

    private static func isHarmless(_ command: Command) -> Bool {
        switch command {
        case .open: true
        case .visit(let url, _): url.scheme == "https"
        default: false
        }
    }

    private static let filler = Set("ok okay theek thik hai achha acha accha haan han arre suno so well um uh hmm yes ठीक है अच्छा हाँ सुनो अरे".split(separator: " ").map { Spelling.plain(String($0)) })
}
