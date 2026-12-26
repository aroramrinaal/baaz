// Baaz's pointer on the tour's stage: it glides to a spot, says in a few words what it does there,
// and leaves a ring where it clicks. The spot is where its tip is, from the stage's top left corner.

import SwiftUI

struct DemoPointer: View {
    var spot: CGPoint
    var isShown = true
    var clicks = 0
    var saying = ""

    var body: some View {
        ZStack(alignment: .topLeading) {
            ClickRing(clicks: clicks).offset(x: -15, y: -15)
            PointerArrow()
                .fill(Palette.amber)
                .stroke(.white, style: StrokeStyle(lineWidth: 1.8, lineJoin: .round))
                .frame(width: 18, height: 18)
                .shadow(color: .black.opacity(0.3), radius: 2.5, y: 1)
            if !saying.isEmpty {
                // To the left of the pointer where there is no room to its right. It takes no room
                // itself, or the pointer would be pushed off its spot.
                label
                    .frame(width: 0, height: 0, alignment: isNearEdge ? .topTrailing : .topLeading)
                    .offset(x: isNearEdge ? -20 : 18, y: isNearEdge ? -12 : 20)
                    .transition(.opacity)
            }
        }
        .offset(x: spot.x, y: spot.y)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .opacity(isShown ? 1 : 0)
        .animation(.glide, value: spot)
        .animation(.easeOut(duration: 0.2), value: isShown)
        .animation(.easeOut(duration: 0.18), value: saying)
    }

    private var isNearEdge: Bool { spot.x > TourStyle.stage.width * 0.7 }

    private var label: some View {
        Text(saying)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Palette.ink)
            .fixedSize()
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(Capsule().fill(.white.opacity(0.94)))
            .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
    }
}
