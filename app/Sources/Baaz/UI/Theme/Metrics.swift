// Sizes and springs that the bar, the card and their window share.

import SwiftUI

enum Metrics {
    static let barWidth: CGFloat = 540
    static let barHeight: CGFloat = 60
    static let falcon: CGFloat = 40
    static let corner: CGFloat = 24
    static let gap: CGFloat = 10
    /// Clear space around the glass, so that its shadow is not cut off by the window's edge.
    static let margin: CGFloat = 30
}

extension Animation {
    /// A card coming up: smooth, with just enough bounce to feel like it landed.
    static let rise = Animation.spring(duration: 0.5, bounce: 0.24)
    static let unfold = Animation.spring(response: 0.42, dampingFraction: 0.82)
    /// Going away: quick, and without a bounce.
    static let leave = Animation.smooth(duration: 0.16)
    static let settle = Animation.spring(response: 0.3, dampingFraction: 0.85)
}
