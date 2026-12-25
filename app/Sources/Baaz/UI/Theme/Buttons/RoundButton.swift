// The round button in the bar: a symbol in a coal circle with a help label.

import SwiftUI

struct RoundButton: View {
    let symbol: String, help: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 34, height: 34)
                .background(Circle().fill(Palette.coal))
                .overlay(Circle().strokeBorder(.white.opacity(0.14)))
                .contentShape(Circle())
        }
        .buttonStyle(Pressable())
        .help(help)
        .accessibilityLabel(help)
    }
}
