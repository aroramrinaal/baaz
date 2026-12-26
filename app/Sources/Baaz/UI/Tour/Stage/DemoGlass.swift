// The glass of the bar and the card, for the tour: the same film and rim, over a frost that blurs
// what is under it inside the window. The real one blurs what is behind the window.

import SwiftUI

private struct DemoGlass: ViewModifier {
    let radius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(Palette.film)
            .background(.ultraThinMaterial)
            .clipShape(shape)
            .overlay { GlassRim(shape: shape) }
            .shadow(color: .black.opacity(0.13), radius: 11, y: 5)
    }
}

extension View {
    func demoGlass(radius: CGFloat = TourStyle.corner) -> some View { modifier(DemoGlass(radius: radius)) }
}
