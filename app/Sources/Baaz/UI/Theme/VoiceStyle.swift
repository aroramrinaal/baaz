// The voice's own part of Baaz's look. A voice is shown as a falcon's wing: folded and grey while Baaz
// waits, opening with the voice, and amber where the voice reaches. Grey and amber mean what they mean
// everywhere else, asleep and awake.

import SwiftUI

enum VoiceStyle {
    // The wing
    static let wing = CGSize(width: 44, height: 36)
    /// The room it takes in the bar: that of the round button it stands in for, so that nothing beside it moves.
    static let wingPlace: CGFloat = 34
    static let feathers = 6
    /// Degrees between the first feather and the last.
    static let foldedSpread = 20.0, readySpread = 46.0, fullSpread = 104.0
    // Solid, because feathers lie over each other. The amber ones pale towards the top of the wing.
    static let restingFeather = Color(hex: 0xB4B4B4)
    static let wakingFeather = Color(hex: 0xA3A3A3)
    static func livingFeather(_ part: Double) -> Color { Palette.amber.mix(with: .white, by: 0.42 * part) }
    static let featherEdge = Color.white.opacity(0.75)

    // The words
    static let font = Font.system(size: 15)
    static let hint = Palette.softInk
    static let said = Palette.ink
    /// Three lines of Latin or Devanagari. Of a longer request the end is shown, which is what is being said.
    static let wordsHeight: CGFloat = 60
}

extension Animation {
    /// The wing following a voice: quick, and without a bounce, so that it does not flutter.
    static let follow = Animation.smooth(duration: 0.14)
    /// The wing folding once the key is up.
    static let foldWing = Animation.spring(duration: 0.38, bounce: 0.12)
}
