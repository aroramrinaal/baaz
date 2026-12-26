// A weight on a spring. It is moved on by hand, so a kick or a new target can come at any moment
// and the movement carries on from the speed it already has.

import Foundation

struct Spring {
    var value: Double
    var speed = 0.0
    var target: Double
    private let stiffness: Double, friction: Double

    /// `response` is about how long one swing takes; `damping` under 1 overshoots, 1 does not.
    init(_ value: Double, response: Double, damping: Double) {
        self.value = value
        target = value
        let pace = 2 * Double.pi / response
        stiffness = pace * pace
        friction = 2 * damping * pace
    }

    mutating func step(_ time: Double) {
        let slices = max(1, Int((time * 480).rounded(.up)))
        let slice = time / Double(slices)
        for _ in 0..<slices {
            speed += (stiffness * (target - value) - friction * speed) * slice
            value += speed * slice
        }
    }

    mutating func snap(to place: Double) {
        value = place
        target = place
        speed = 0
    }

    func isAtRest(within near: Double) -> Bool { abs(target - value) < near && abs(speed) < near * 12 }
}
