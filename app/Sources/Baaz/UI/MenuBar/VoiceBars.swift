// Four bars that rise and fall with the voice, and are dots while there is none. With less motion asked for, their
// height stays and only the colour follows.

import SwiftUI

struct VoiceBars: View {
    @ObservedObject var meter: VoiceMeter
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var look

    /// The middle ones reach highest, as in speech, and no two are alike.
    private static let shares = [0.62, 1, 0.8, 0.5]
    private static let low: CGFloat = 3
    static let high: CGFloat = 14, gap: CGFloat = 2.5, count = shares.count

    var body: some View {
        HStack(spacing: Self.gap) {
            ForEach(Self.shares.indices, id: \.self) { place in
                Capsule()
                    .fill(IconStyle.amber(look))
                    .opacity(reduceMotion ? 0.4 + 0.6 * meter.level : 1)
                    .frame(width: 3, height: height(Self.shares[place]))
                    // One after the other, so that they ripple.
                    .animation(.spring(duration: 0.16 + 0.05 * Double(place), bounce: 0.2), value: meter.level)
            }
        }
        .frame(height: Self.high)
    }

    private func height(_ share: Double) -> CGFloat {
        reduceMotion ? Self.high * share * 0.7 : Self.low + (Self.high - Self.low) * min(1, meter.level * 1.25) * share
    }
}
