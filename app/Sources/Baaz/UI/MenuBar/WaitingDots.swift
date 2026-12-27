// The voice's bars come to rest: dots that light up one after the other while the last words are on their way.

import SwiftUI

struct WaitingDots: View {
    let isStill: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var look

    var body: some View {
        if isStill || reduceMotion { dots(lit: 1) } else {
            PhaseAnimator(Array(0..<VoiceBars.count)) { dots(lit: $0) } animation: { _ in .easeInOut(duration: 0.18) }
        }
    }

    private func dots(lit: Int) -> some View {
        HStack(spacing: VoiceBars.gap) {
            ForEach(0..<VoiceBars.count, id: \.self) { place in
                Circle().fill(IconStyle.amber(look)).opacity(place == lit ? 1 : 0.35).frame(width: 3, height: 3)
            }
        }
        .frame(height: VoiceBars.high)
    }
}
