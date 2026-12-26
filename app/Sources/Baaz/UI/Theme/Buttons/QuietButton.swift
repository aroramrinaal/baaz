// A quiet icon button that darkens on hover, used in notes and cards.

import SwiftUI

struct QuietButton: View {
    let symbol: String, help: String
    var action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Palette.softInk)
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.black.opacity(hover ? 0.1 : 0)))
                .contentShape(Circle())
        }
        .buttonStyle(Pressable())
        .onHover { hover = $0 }
        .help(help)
        .accessibilityLabel(help)
    }
}
