// The orb: Baaz's face, and all that is left of the bar when nothing goes on.
// While it works the falcon looks about and blinks, and an amber light goes round the rim.

import SwiftUI

struct Orb: View {
    enum Mood { case resting, watching, thinking, troubled }
    var mood = Mood.resting
    var size = Metrics.orb
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Runs only while Baaz works, so an idle orb costs nothing.
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !moving)) { timeline in
            let t = moving ? timeline.date.timeIntervalSinceReferenceDate : 0
            Falcon(eye: moving ? Self.lid(at: t) : mood == .troubled ? 0 : 1, glance: moving ? Self.look(at: t) : 0)
                .padding(size * 0.13)
                .background(Circle().fill(Palette.paper))
                .overlay(Circle().strokeBorder(Palette.edge, lineWidth: max(0.75, size * 0.012)))
                .overlay { if mood == .thinking { light(turned: t * 200) } }
        }
        .frame(width: size, height: size)
        .compositingGroup()  // one shadow for the whole orb, none from the falcon onto itself
        .shadow(color: .black.opacity(0.14), radius: size * 0.08, y: size * 0.04)
        .animation(.easeInOut(duration: 0.3), value: mood)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Baaz")
    }

    private var moving: Bool { mood == .thinking && !reduceMotion }

    private func light(turned degrees: Double) -> some View {
        let width = max(1.5, size * 0.045)
        return Circle()
            .inset(by: width / 2)
            .trim(from: 0, to: 0.45)
            .stroke(
                AngularGradient(colors: [Palette.amber.opacity(0), Palette.amber], center: .center, startAngle: .zero, endAngle: .degrees(162)),
                style: StrokeStyle(lineWidth: width, lineCap: .round)
            )
            .rotationEffect(.degrees(degrees.truncatingRemainder(dividingBy: 360)))
            .transition(.opacity)
    }

    /// Open, but for a quick blink every few seconds.
    static func lid(at t: Double) -> CGFloat {
        let since = t.truncatingRemainder(dividingBy: 3.4)
        return since < 0.18 ? abs(since - 0.09) / 0.09 : 1
    }

    /// Slowly from one side to the other, resting at each.
    static func look(at t: Double) -> CGFloat { max(-1, min(1, sin(t * 1.5) * 1.8)) }
}
