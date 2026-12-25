// Baaz means falcon, and this is it. The eye tells how Baaz is: open and amber, or shut.

import SwiftUI

struct Falcon: View {
    /// 1 is wide open and 0 is shut.
    var eye: CGFloat = 1
    /// Where it looks: -1 is back over its shoulder and 1 is ahead.
    var glance: CGFloat = 0

    var body: some View {
        GeometryReader { space in
            let unit = min(space.size.width, space.size.height)
            ZStack {
                FalconPart.plumage.fill(Color(hex: 0xD0D0D0))
                FalconPart.hood.fill(Palette.ink)
                FalconPart.beak.fill(Color(hex: 0x3D3D3D))
                ZStack {
                    FalconPart.iris.fill(Palette.amber)
                    FalconPart.pupil.fill(Palette.ink).offset(x: unit * 0.025 * glance)
                }
                .mask { FalconPart.iris }
                .scaleEffect(y: max(0.08, eye), anchor: Self.brow)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// The eye shuts towards the middle of its upper lid.
    private static let brow = UnitPoint(x: 0.675, y: 0.29)
}
