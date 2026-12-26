// What Baaz is doing, over a line of light that runs for as long as it takes.

import SwiftUI

struct StatusLine: View {
    let text: String
    var isPaused = false

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(text)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .contentTransition(.opacity)
                .animation(.easeOut(duration: 0.2), value: text)
            LightLine().opacity(isPaused ? 0 : 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}
