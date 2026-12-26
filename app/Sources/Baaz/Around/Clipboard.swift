// The clipboard: putting a text there, and noticing whether something was put there. What it holds is never
// read, since it may well be a password.

import AppKit

enum Clipboard {
    static var count: Int { NSPasteboard.general.changeCount }

    static func put(_ text: String) -> Bool {
        NSPasteboard.general.clearContents()
        return NSPasteboard.general.setString(text, forType: .string)
    }

    /// Whether these keys copy. An app takes a moment to do it.
    static func isCopying(_ step: Step) -> Bool {
        guard case .event("key", let keys, let holding) = step else { return false }
        return Chord.all(in: keys, held: Set(holding.compactMap(Chord.modifier))).contains { $0.held == ["cmd"] && ["c", "x"].contains($0.key) }
    }

    static func changed(since before: Int) async -> Bool {
        for _ in 0..<10 where count == before { try? await Task.sleep(for: .milliseconds(30)) }
        return count != before
    }
}
