// A four-petalled flower, the kind block printers use. It marks the step Baaz is on.

import SwiftUI

struct Petal: Shape {
    func path(in rect: CGRect) -> Path {
        let reach = min(rect.width, rect.height) / 2
        var one = Path()
        one.move(to: .zero)
        one.addCurve(to: CGPoint(x: 0, y: -reach), control1: CGPoint(x: -reach * 0.62, y: -reach * 0.35), control2: CGPoint(x: -reach * 0.35, y: -reach * 0.85))
        one.addCurve(to: .zero, control1: CGPoint(x: reach * 0.35, y: -reach * 0.85), control2: CGPoint(x: reach * 0.62, y: -reach * 0.35))
        var flower = Path()
        for quarter in 0..<4 { flower.addPath(one, transform: CGAffineTransform(rotationAngle: .pi / 2 * Double(quarter))) }
        return flower.applying(CGAffineTransform(translationX: rect.midX, y: rect.midY))
    }
}

/// The flower turning, for as long as something is under way.
struct TurningPetal: View {
    var size: CGFloat = 15
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Petal()
                .fill(Palette.amber)
                .rotationEffect(.degrees((t * 80).truncatingRemainder(dividingBy: 360)))
                .scaleEffect(1 + 0.08 * sin(t * 3))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
