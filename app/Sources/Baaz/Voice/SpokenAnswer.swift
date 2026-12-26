// A yes or no said out loud. It is stricter than a typed one: speech recognition writes "Okay" or "Ha" for
// a cough or a hum, so those are not a yes, and an answer counts only for the question it was said to.

import Foundation

enum SpokenAnswer {
    case answer, unclear, late, request

    /// `asked` is the question that was open as the user began to talk, `open` the one that is now.
    static func judge(_ text: String, asked: UUID?, open: UUID?, isCommand: Bool) -> SpokenAnswer {
        if asked == nil, open == nil { return .request }
        let answer = Question.read(text)
        if answer == .yes, isFaint(text) { return open == nil ? .late : .unclear }
        if answer != .none { return asked == open ? .answer : .late }
        // Something short that is no command was most likely meant as an answer.
        return open != nil && !isCommand && Spelling.words(text).count <= 3 ? .unclear : .request
    }

    private static func isFaint(_ text: String) -> Bool {
        Set(Spelling.words(text)).isSubset(of: faint)
    }

    private static let faint = Set(["ok", "okay", "y", "ha", "हा"].map(Spelling.plain))
}
