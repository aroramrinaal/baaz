// Apps in which hardly anything can go wrong: a calculator, a text editor, notes, reminders. What the fixed
// rules are not sure about is not worth a question there, nor the time to ask the decision model. Names
// that send, delete or lose something ("Delete", "Don't Save", "Share") still ask, as everywhere.

import Foundation

enum CalmApps {
    /// Here not even "Clear" or ⌫ loses anything.
    private static let toys: Set<String> = ["com.apple.calculator", "com.apple.digitalcolormeter", "com.apple.dictionary", "com.apple.weather", "com.apple.clock"]
    private static let calm: Set<String> = [
        "com.apple.textedit", "com.apple.notes", "com.apple.reminders", "com.apple.stickies", "com.apple.preview", "com.apple.freeform", "com.apple.maps", "com.apple.fontbook",
        "com.apple.iwork.pages", "com.apple.iwork.numbers", "com.apple.iwork.keynote",
    ]

    /// Buttons that empty a display, not somebody's work.
    private static let emptying: Set<String> = ["clear", "all clear", "delete", "backspace", "reset", "ac", "c"]

    static func settles(_ verdict: GateRules.Verdict, _ deed: Deed, at place: Place) -> GateRules.Verdict {
        let app = place.app.lowercased()
        if verdict == .unclear, CalmPages.isHarmless(deed, at: place) { return .pass }
        guard verdict != .pass, !place.spot.isSecure, place.sites.isEmpty, !Risky.isRisky(dialog: place.dialog) else { return verdict }
        if verdict == .unclear { return toys.contains(app) || calm.contains(app) || CalmSettings.isHarmless(deed, at: place) ? .pass : .unclear }
        guard toys.contains(app), place.dialog.isEmpty else { return verdict }
        switch deed {
        case .press: return emptying.contains(place.spot.label.lowercased()) ? .pass : verdict
        case .key(let chord): return ["backspace", "delete"].contains(chord.key) && chord.held.isEmpty ? .pass : verdict
        case .drop, .write: return verdict
        }
    }
}
