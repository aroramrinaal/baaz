// The one glass surface everything floats on: clear enough to feel like glass, white enough to read.
// The glass lies behind the content instead of around it: around it, macOS turns each piece light
// or dark by what is under it, and the bar and the card would not match.

import SwiftUI

private struct Glass: ViewModifier {
    let radius: CGFloat
    let lift: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(shape.fill(Palette.pane.opacity(0.82)))
            .clipShape(shape)
            .background { Color.clear.glassEffect(.regular, in: shape) }
            .overlay(shape.strokeBorder(rim, lineWidth: 1).allowsHitTesting(false))
            .shadow(color: .black.opacity(0.13), radius: lift, y: lift * 7 / 16)
    }

    private var rim: LinearGradient {
        LinearGradient(colors: [.white, .white.opacity(0.5), Palette.edge], startPoint: .top, endPoint: .bottom)
    }
}

extension View {
    /// `lift` is how far its shadow spreads; the window needs about twice that around the glass.
    func glass(radius: CGFloat = Metrics.corner, lift: CGFloat = 16) -> some View { modifier(Glass(radius: radius, lift: lift)) }
}
