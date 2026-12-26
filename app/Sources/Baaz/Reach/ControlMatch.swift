// Which controls carry exactly the name that was said. Case, punctuation, a shortcut in brackets and the
// script of a borrowed word do not count: डाउनलोड is "Download". Anything less exact is for the brain.

import Foundation

enum ControlMatch {
    static func exact(_ target: Target, in controls: [Control]) -> [Control] {
        let whole = named(target.full, in: controls)
        var found = target.kind == nil || whole.isEmpty ? named(target.name, in: controls) : whole
        if let kind = target.kind {
            let fitting = found.filter { $0.fits(kind) }
            if !fitting.isEmpty { found = fitting }
        }
        return apart(found)
    }

    private static func named(_ name: String, in controls: [Control]) -> [Control] {
        let wanted = key(name)
        return wanted.isEmpty ? [] : controls.filter { key($0.label) == wanted }
    }

    static func key(_ label: String) -> String {
        var label = label
        // "Send (⌘Enter)"
        if let open = label.lastIndex(of: "("), label[open...].contains(where: { "⌘⌃⌥⇧".contains($0) }) || label[open...].lowercased().contains("ctrl") {
            label = String(label[..<open])
        }
        let words = Spelling.words(label).map { BorrowedWords.latin[$0] ?? $0 }.joined(separator: " ")
        // A label made only of signs, such as "+" or "…", is still a label.
        return words.isEmpty ? Spelling.plain(label).trimmingCharacters(in: .whitespaces) : words
    }

    /// A link and the picture in it are one thing to press: the outer one stays.
    private static func apart(_ controls: [Control]) -> [Control] {
        var kept: [Control] = []
        for control in controls where !kept.contains(where: { $0.frame.insetBy(dx: -2, dy: -2).contains(control.frame) }) { kept.append(control) }
        return kept
    }
}
