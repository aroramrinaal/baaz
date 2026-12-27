// Everything the gate needs from outside, so that it can be tried out without a screen, a brain or hands.

import CoreGraphics

struct GateSenses: Sendable {
    /// What is at a point, and what has the keyboard.
    var at: @Sendable (CGPoint) async -> Place
    var focus: @Sendable () async -> Place
    /// Whether Baaz's own bar has the keyboard.
    var isOwnKeyboard: @Sendable () async -> Bool
    /// True when the user should be asked, nil when the check failed.
    var isRisky: @Sendable (Deed, Place, _ request: String) async -> Bool?
    var ask: @Sendable (Question, CGPoint?) async -> Question.Answer
    /// Carries a step out; nil when it was dropped, as it is when the hands let go of everything after the ticket was drawn.
    var carry: @Sendable (Step, _ ticket: Int) async -> Double?
    /// Lets go of all keys, and of the mouse button back where it was pressed.
    var letGo: @Sendable (_ ticket: Int) async -> Void
    /// Where a step points, and a step that points somewhere.
    var points: @Sendable (String, [String]) -> [CGPoint]
    var aim: @Sendable (String, [CGPoint]) -> Step?
    /// The brain takes no new turn between the two; `letGo` says that nothing is held any more.
    var hold: @Sendable (_ act: Int) -> Void
    var resume: @Sendable (_ act: Int, _ letGo: Bool) -> Void
    var pause: @Sendable (_ milliseconds: Int) async -> Void
    /// Whether the browser has written something of its own behind what was typed.
    var hasAddition: @Sendable (Place) async -> Bool = { _ in false }
}
