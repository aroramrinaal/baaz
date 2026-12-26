// The one glass surface everything floats on: frost, a thin film of white, and a lit rim.
// Its own frost, not macOS's glassEffect: that one darkens a bar over a dark wallpaper but not
// a card, so the two would not match, and its clear kind lets words behind the bar show through.

import SwiftUI

private struct Glass: ViewModifier {
    let radius: CGFloat
    let lift: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(Palette.film)
            .background { Frost() }
            .clipShape(shape)
            .overlay { GlassRim(shape: shape) }
            .shadow(color: .black.opacity(0.13), radius: lift, y: lift * 7 / 16)
    }
}

extension View {
    /// `lift` is how far its shadow spreads; the window needs about twice that around the glass.
    func glass(radius: CGFloat = Metrics.corner, lift: CGFloat = 16) -> some View { modifier(Glass(radius: radius, lift: lift)) }
}
