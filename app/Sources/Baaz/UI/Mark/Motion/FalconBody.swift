// The falcon's neck, eye and stance as springs. It knows how to move but not why: FalconMind
// sets the targets and gives the kicks.
// A falcon keeps its head still in the air while its perch moves, so when the bar is carried
// off the head stays where it was, and then the neck pulls it along.

import CoreGraphics

struct FalconBody {
    var facing = Spring(1, response: 0.24, damping: 0.74)
    var pitch = Spring(0, response: 0.3, damping: 0.6)
    var gazeX = Spring(0, response: 0.14, damping: 0.9)
    var gazeY = Spring(0, response: 0.14, damping: 0.9)
    var eye = Spring(1, response: 0.13, damping: 0.95)
    var height = Spring(1, response: 0.36, damping: 0.5)
    private var neckX = Spring(0, response: 0.46, damping: 0.42)
    private var neckY = Spring(0, response: 0.46, damping: 0.42)

    /// The perch moved by this much, in sizes of the falcon.
    mutating func carried(by way: CGVector) {
        neckX.value -= way.dx
        neckY.value -= way.dy
    }

    mutating func step(_ time: Double) {
        facing.step(time)
        pitch.step(time)
        gazeX.step(time)
        gazeY.step(time)
        eye.step(time)
        height.step(time)
        neckX.step(time)
        neckY.step(time)
    }

    var isAtRest: Bool {
        pitch.isAtRest(within: 0.05) && [facing, gazeX, gazeY, eye, height, neckX, neckY].allSatisfy { $0.isAtRest(within: 0.004) }
    }

    /// Go straight to where everything was heading, for people who asked for less motion.
    mutating func settle() {
        for part in [\Self.facing, \.pitch, \.gazeX, \.gazeY, \.eye, \.height] { self[keyPath: part].snap(to: self[keyPath: part].target) }
        neckX.snap(to: 0)
        neckY.snap(to: 0)
    }

    var pose: FalconPose {
        let left = CGPoint(x: Self.held(neckX.value), y: Self.held(neckY.value))
        return FalconPose(
            eye: max(0, min(1.12, eye.value)),
            gaze: CGPoint(x: gazeX.value, y: gazeY.value),
            facing: facing.value,
            pitch: pitch.value,
            roll: left.x * 17,
            shift: CGPoint(x: left.x * 0.1, y: left.y * 0.08),
            height: max(0.8, min(1.15, height.value))
        )
    }

    /// The neck gives easily at first and then hardly at all, so the head never leaves its place.
    private static func held(_ stretch: Double) -> Double { tanh(stretch * 1.4) }
}
