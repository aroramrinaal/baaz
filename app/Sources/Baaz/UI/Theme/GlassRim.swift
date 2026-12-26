// The edge that makes a sheet read as glass: light caught along the top, a soft glow just
// inside it, and a little of the light coming out again at the bottom.

import SwiftUI

struct GlassRim<S: InsettableShape>: View {
    let shape: S

    var body: some View {
        ZStack {
            shape
                .stroke(LinearGradient(colors: [.white.opacity(0.9), .white.opacity(0), .white.opacity(0.35)], startPoint: .top, endPoint: .bottom), lineWidth: 6)
                .blur(radius: 3)
                .clipShape(shape)
            shape.strokeBorder(
                LinearGradient(
                    stops: [.init(color: .white, location: 0), .init(color: .white.opacity(0.35), location: 0.45), .init(color: .white.opacity(0.8), location: 1)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ),
                lineWidth: 1
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
