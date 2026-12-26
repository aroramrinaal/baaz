// Baaz's face: the falcon, moving. It sits straight on the glass, and it is all that is left
// of the bar when nothing goes on.

import SwiftUI

struct LivingFalcon: View {
    var cues = FalconCues()
    var size = Metrics.falcon
    @State private var motion = FalconMotion()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        PosedFalcon(motion: motion)
            .background { Perch(motion: motion) }
            .frame(width: size, height: size)
            .geometryGroup()  // or the falcon slides away from its place while the bar opens
            .onAppear {
                motion.isStill = reduceMotion
                motion.take(cues)
            }
            .onChange(of: cues) { motion.take(cues) }
            .onChange(of: reduceMotion) { motion.isStill = reduceMotion }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Baaz")
    }
}

/// Reads the pose by itself, so that a frame redraws the falcon and nothing around it.
private struct PosedFalcon: View {
    let motion: FalconMotion
    var body: some View { Falcon(pose: motion.pose) }
}
