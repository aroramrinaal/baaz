// What Baaz is doing, over a line of light that runs for as long as it takes.

import SwiftUI

struct StatusLine: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(text)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .contentTransition(.opacity)
                .animation(.easeOut(duration: 0.2), value: text)
            light
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    private var light: some View {
        GeometryReader { space in
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
                let turn = (timeline.date.timeIntervalSinceReferenceDate / 1.6).truncatingRemainder(dividingBy: 1)
                let long = space.size.width * 0.42
                Capsule()
                    .fill(LinearGradient(colors: [Palette.amber.opacity(0), Palette.amber, Palette.amber.opacity(0)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: long)
                    .offset(x: -long + (space.size.width + long) * turn)
            }
        }
        .frame(height: 2)
        .background(Capsule().fill(Palette.well))
        .clipShape(Capsule())
    }
}
