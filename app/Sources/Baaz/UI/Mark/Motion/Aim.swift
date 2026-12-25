// Which way to point the head and the eye to look at something.

import CoreGraphics

struct Aim: Equatable {
    var facing = 1.0
    var pitch = 0.0
    var gaze = CGPoint.zero

    static let ahead = Aim()

    init(facing: Double = 1, pitch: Double = 0, gaze: CGPoint = .zero) {
        self.facing = facing
        self.pitch = pitch
        self.gaze = gaze
    }

    /// The head does part of the work and the eye the rest. Straight above or below, it keeps
    /// facing the way it did, or it would flicker from side to side.
    init(at way: CGVector, from now: Double) {
        facing = abs(way.dx) < 16 ? (now < 0 ? -1 : 1) : (way.dx < 0 ? -1 : 1)
        let slope = atan2(way.dy, max(abs(way.dx), 40)) * 180 / .pi
        pitch = max(-17, min(17, slope * 0.3))
        gaze = CGPoint(x: min(1, abs(way.dx) / 90), y: max(-1, min(1, way.dy / 110)))
    }
}
