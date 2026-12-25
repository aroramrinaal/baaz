// The falcon's outlines, a peregrine's head looking right, one shape for each colour.
// The points are on the drawing's own grid; `box` is the square on it that the head fills.

import SwiftUI

enum FalconPart: Shape {
    /// The pale cheek and throat. The hood lies over its upper edge.
    case plumage
    /// The dark hood, with the stripe down the cheek that peregrines have.
    case hood
    case beak, iris, pupil
    /// The light in its eye.
    case glint

    private static let box = CGRect(x: 26, y: 36, width: 160, height: 160)

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let place = CGAffineTransform(translationX: rect.midX - side / 2, y: rect.midY - side / 2)
            .scaledBy(x: side / Self.box.width, y: side / Self.box.height)
            .translatedBy(x: -Self.box.minX, y: -Self.box.minY)
        return outline.applying(place)
    }

    private var outline: Path {
        var path = Path()
        switch self {
        case .plumage:
            path.move(to: CGPoint(x: 160, y: 106))
            path.addCurve(to: CGPoint(x: 157, y: 154), control1: CGPoint(x: 150, y: 116), control2: CGPoint(x: 148, y: 134))
            path.addCurve(to: CGPoint(x: 60, y: 192), control1: CGPoint(x: 140, y: 180), control2: CGPoint(x: 104, y: 196))
            path.addCurve(to: CGPoint(x: 28, y: 150), control1: CGPoint(x: 44, y: 182), control2: CGPoint(x: 32, y: 168))
            path.addLine(to: CGPoint(x: 70, y: 90))
            path.addLine(to: CGPoint(x: 150, y: 96))
        case .hood:
            path.move(to: CGPoint(x: 165, y: 74))
            path.addCurve(to: CGPoint(x: 110, y: 40), control1: CGPoint(x: 158, y: 56), control2: CGPoint(x: 138, y: 42))
            path.addCurve(to: CGPoint(x: 41, y: 82), control1: CGPoint(x: 80, y: 38), control2: CGPoint(x: 54, y: 54))
            path.addCurve(to: CGPoint(x: 28, y: 154), control1: CGPoint(x: 31, y: 104), control2: CGPoint(x: 27, y: 128))
            path.addCurve(to: CGPoint(x: 90, y: 113), control1: CGPoint(x: 40, y: 130), control2: CGPoint(x: 62, y: 116))
            path.addCurve(to: CGPoint(x: 111, y: 134), control1: CGPoint(x: 104, y: 112), control2: CGPoint(x: 110, y: 121))
            path.addCurve(to: CGPoint(x: 124, y: 173), control1: CGPoint(x: 112, y: 149), control2: CGPoint(x: 116, y: 161))
            path.addCurve(to: CGPoint(x: 144, y: 124), control1: CGPoint(x: 134, y: 158), control2: CGPoint(x: 141, y: 140))
            path.addCurve(to: CGPoint(x: 162, y: 106), control1: CGPoint(x: 146, y: 113), control2: CGPoint(x: 152, y: 107))
            path.addCurve(to: CGPoint(x: 165, y: 74), control1: CGPoint(x: 168, y: 96), control2: CGPoint(x: 168, y: 84))
        case .beak:
            path.move(to: CGPoint(x: 165, y: 74))
            path.addCurve(to: CGPoint(x: 184, y: 107), control1: CGPoint(x: 178, y: 78), control2: CGPoint(x: 186, y: 90))
            path.addCurve(to: CGPoint(x: 175, y: 126), control1: CGPoint(x: 183, y: 115), control2: CGPoint(x: 180, y: 121))
            path.addCurve(to: CGPoint(x: 162, y: 106), control1: CGPoint(x: 175, y: 116), control2: CGPoint(x: 171, y: 109))
            path.addCurve(to: CGPoint(x: 165, y: 74), control1: CGPoint(x: 167, y: 96), control2: CGPoint(x: 168, y: 84))
        case .iris:
            path.move(to: CGPoint(x: 118, y: 73))
            path.addLine(to: CGPoint(x: 150, y: 82))
            path.addCurve(to: CGPoint(x: 132, y: 97), control1: CGPoint(x: 149, y: 93), control2: CGPoint(x: 141, y: 99))
            path.addCurve(to: CGPoint(x: 118, y: 73), control1: CGPoint(x: 122, y: 95), control2: CGPoint(x: 116, y: 85))
        case .pupil:
            path.move(to: CGPoint(x: 127, y: 75.5))
            path.addLine(to: CGPoint(x: 143, y: 80))
            path.addCurve(to: CGPoint(x: 132, y: 90), control1: CGPoint(x: 142, y: 88), control2: CGPoint(x: 137, y: 91))
            path.addCurve(to: CGPoint(x: 127, y: 75.5), control1: CGPoint(x: 127, y: 88), control2: CGPoint(x: 125, y: 82))
        case .glint:
            path.addEllipse(in: CGRect(x: 126.5, y: 78, width: 5, height: 5))
        }
        path.closeSubpath()
        return path
    }
}
