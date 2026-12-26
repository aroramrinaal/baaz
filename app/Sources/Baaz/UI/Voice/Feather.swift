// One flight feather, lying to the right of its root: straight along the front, fuller behind, and with
// a rounded tip.

import SwiftUI

struct Feather: Shape {
    func path(in rect: CGRect) -> Path {
        let long = rect.width, wide = rect.height, middle = rect.midY
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + long * x, y: middle + wide * y) }
        var path = Path()
        path.move(to: at(0, 0))
        path.addCurve(to: at(0.9, -0.36), control1: at(0.2, -0.3), control2: at(0.55, -0.42))
        path.addCurve(to: at(0.92, 0.18), control1: at(1.03, -0.32), control2: at(1.03, 0.04))
        path.addCurve(to: at(0, 0), control1: at(0.66, 0.56), control2: at(0.24, 0.5))
        path.closeSubpath()
        return path
    }
}
