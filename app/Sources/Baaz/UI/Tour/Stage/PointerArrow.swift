// The arrowhead of Baaz's own pointer, as the overlay draws it on the screen. Its tip is the
// top left corner.

import SwiftUI

struct PointerArrow: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: rect.origin)
        for (x, y) in [(6.6, 17.5), (8.9, 8.9), (17.5, 6.6)] { path.addLine(to: CGPoint(x: rect.minX + x, y: rect.minY + y)) }
        path.closeSubpath()
        return path
    }
}
