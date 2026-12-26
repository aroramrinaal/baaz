// The ring that opens where the pointer clicks, once for each click.

import SwiftUI

struct ClickRing: View {
    /// How many clicks there have been.
    let clicks: Int

    private struct Ring { var size = 0.6, strength = 0.0 }

    var body: some View {
        Circle()
            .fill(Palette.amber.opacity(0.14))
            .strokeBorder(Palette.amber, lineWidth: 1.4)
            .frame(width: 30, height: 30)
            .keyframeAnimator(initialValue: Ring(), trigger: clicks) { ring, now in
                ring.scaleEffect(now.size).opacity(now.strength)
            } keyframes: { _ in
                KeyframeTrack(\.size) {
                    MoveKeyframe(0.6)
                    CubicKeyframe(1.15, duration: 0.5)
                }
                KeyframeTrack(\.strength) {
                    MoveKeyframe(0)
                    LinearKeyframe(1, duration: 0.12)
                    LinearKeyframe(0, duration: 0.38)
                }
            }
    }
}
