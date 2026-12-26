// A line of light that runs for as long as something takes.

import SwiftUI

struct LightLine: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { space in
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
                let turn = (timeline.date.timeIntervalSinceReferenceDate / 1.6).truncatingRemainder(dividingBy: 1)
                let long = space.size.width * 0.42
                Capsule()
                    .fill(LinearGradient(colors: [Palette.amber.opacity(0), Palette.amber, Palette.amber.opacity(0)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: long)
                    .offset(x: reduceMotion ? (space.size.width - long) / 2 : -long + (space.size.width + long) * turn)
            }
        }
        .frame(height: 2)
        .background(Capsule().fill(Palette.well))
        .clipShape(Capsule())
        .accessibilityHidden(true)
    }
}
