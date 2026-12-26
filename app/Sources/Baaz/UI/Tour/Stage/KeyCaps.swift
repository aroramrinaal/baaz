// The two keys that call Baaz, ⌥ and Space, as caps that go down when they are pressed.

import SwiftUI

struct KeyCaps: View {
    var isDown = false

    var body: some View {
        HStack(spacing: 6) {
            cap("⌥", wide: 40)
            cap("space", wide: 112)
        }
        .animation(.snappy(duration: 0.14), value: isDown)
    }

    private func cap(_ legend: String, wide: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        return Text(legend)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Palette.softInk)
            .frame(width: wide, height: 34)
            .background { shape.fill(Palette.paper) }
            .overlay { shape.fill(.black.opacity(isDown ? 0.07 : 0)) }
            .overlay { shape.strokeBorder(Palette.edge) }
            .shadow(color: .black.opacity(isDown ? 0.06 : 0.16), radius: isDown ? 1 : 4, y: isDown ? 0.5 : 2.5)
            .offset(y: isDown ? 1.5 : 0)
    }
}
