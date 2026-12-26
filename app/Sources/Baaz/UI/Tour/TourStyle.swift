// The tour's own sizes. Its scenes show the real bar and card, a little narrower, so that a whole
// screen's worth fits in the welcome window.

import SwiftUI

enum TourStyle {
    /// The pretend screen every scene plays on.
    static let stage = CGSize(width: 432, height: 388)
    /// How much of the stage the pretend app's window takes, from the top.
    static let windowHeight: CGFloat = 258
    static let barHeight: CGFloat = 52
    static let falcon: CGFloat = 34
    static let corner: CGFloat = 21
    static let gap: CGFloat = 8
    static let font = Font.system(size: 15)
}

extension Animation {
    /// The pointer on its way: the curve the real one has, slowed down so that the eye can follow.
    static let glide = Animation.timingCurve(0.25, 0.8, 0.25, 1, duration: 0.75)
}
