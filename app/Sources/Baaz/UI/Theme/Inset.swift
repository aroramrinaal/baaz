// A shallow dip in the glass, for what sits on it: chips, replies, step marks, rows.

import SwiftUI

extension View {
    func inset(in shape: some InsettableShape, tint: Color = Palette.well) -> some View {
        background {
            shape.fill(tint)
            shape.strokeBorder(LinearGradient(colors: [.black.opacity(0.05), .white.opacity(0.55)], startPoint: .top, endPoint: .bottom), lineWidth: 0.75)
        }
    }

    func inset(radius: CGFloat, tint: Color = Palette.well) -> some View {
        inset(in: RoundedRectangle(cornerRadius: radius, style: .continuous), tint: tint)
    }
}
