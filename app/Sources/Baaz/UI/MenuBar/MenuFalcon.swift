// The falcon at 18 points in the colour of the menu bar's text. The eye is a hole at rest and amber when Baaz is
// awake; at work it glows and fades slowly, and holds still when less motion is asked for.

import SwiftUI

struct MenuFalcon: View {
    let isAwake: Bool, breathes: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var look

    var body: some View {
        // That colour lets a little through, so it is laid on once: parts that overlap would show.
        Rectangle().fill(.primary)
            .mask { head }
            .overlay { if isAwake { eye.transition(.opacity) } }
    }

    private var head: some View {
        ZStack {
            FalconPart.plumage.opacity(0.36)
            FalconPart.hood
            FalconPart.beak
            FalconPart.iris.blendMode(.destinationOut)
        }
        .compositingGroup()
    }

    @ViewBuilder private var eye: some View {
        let iris = FalconPart.iris.fill(IconStyle.eye(look))
        if breathes, !reduceMotion {
            iris.phaseAnimator([1, 0.35]) { $0.opacity($1) } animation: { _ in .easeInOut(duration: 0.8) }
        } else {
            iris
        }
    }
}
