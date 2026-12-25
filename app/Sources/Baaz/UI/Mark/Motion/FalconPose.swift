// One moment of the falcon, ready to be drawn. Lengths are parts of the falcon's own size.

import CoreGraphics

struct FalconPose: Equatable {
    /// 1 is wide open and 0 is shut.
    var eye = 1.0
    /// Where the pupil sits: x runs from behind (-1) to ahead (1), y from up (-1) to down (1).
    var gaze = CGPoint.zero
    /// 1 looks right and -1 left; in between, the head is turning.
    var facing = 1.0
    /// Degrees the beak points down.
    var pitch = 0.0
    /// Degrees the whole head leans, clockwise, whichever way it faces.
    var roll = 0.0
    /// How far the head has been left behind by its perch.
    var shift = CGPoint.zero
    /// 1 stands as usual, less is crouched and more is stretched.
    var height = 1.0
}
