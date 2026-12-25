// Baaz means falcon, and this is it, drawn in one pose.
// The head turns on its neck; the eye tells how Baaz is: open and amber, or shut.

import SwiftUI

struct Falcon: View {
    var pose = FalconPose()

    var body: some View {
        GeometryReader { space in
            let unit = min(space.size.width, space.size.height)
            head(unit)
                .rotationEffect(.degrees(pose.pitch), anchor: Self.neck)
                .scaleEffect(x: turned, y: pose.height, anchor: .bottom)
                .rotationEffect(.degrees(pose.roll), anchor: .bottom)
                .offset(x: unit * pose.shift.x, y: unit * pose.shift.y)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func head(_ unit: CGFloat) -> some View {
        ZStack {
            FalconPart.plumage.fill(Color(hex: 0xD0D0D0))
            FalconPart.hood.fill(Palette.ink)
            FalconPart.beak.fill(Color(hex: 0x3D3D3D))
            ZStack {
                FalconPart.iris.fill(Palette.amber)
                FalconPart.pupil.fill(Palette.ink).offset(x: unit * 0.025 * pose.gaze.x, y: unit * 0.018 * pose.gaze.y)
                FalconPart.glint.fill(.white.opacity(0.9))
            }
            .mask { FalconPart.iris }
            .scaleEffect(y: max(0.08, pose.eye), anchor: Self.brow)
        }
    }

    /// Never thinner than this halfway round, where a flat drawing would vanish.
    private var turned: CGFloat { pose.facing < 0 ? min(-0.34, pose.facing) : max(0.34, pose.facing) }

    private static let neck = UnitPoint(x: 0.34, y: 0.86)
    /// The eye shuts towards the middle of its upper lid.
    private static let brow = UnitPoint(x: 0.675, y: 0.29)
}
