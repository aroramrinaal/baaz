// One moment of the falcon, ready to be drawn. Lengths are parts of the falcon's own size.

import CoreGraphics

struct FalconPose: Equatable {
    /// 1 is wide open and 0 is shut.
    var eye = 1.0
    /// Degrees the beak points down.
    var pitch = 0.0
    /// Degrees the whole head leans, clockwise.
    var roll = 0.0
    /// How far the head has been left behind by its perch.
    var shift = CGPoint.zero
    /// 1 stands as usual, less is crouched and more is stretched.
    var height = 1.0
}
