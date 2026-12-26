// Where the window goes: it stands on the middle of its bottom edge and grows upwards,
// but a tall card never leaves the screen.

import CoreGraphics

struct Placement {
    /// The middle of the glass's bottom edge, in AppKit's coordinates.
    var foot = CGPoint.zero
    var margin = Metrics.margin

    static func home(in screen: CGRect) -> CGPoint { CGPoint(x: screen.midX, y: screen.minY + 16) }

    func frame(for size: CGSize, in screen: CGRect) -> CGRect {
        var origin = CGPoint(x: foot.x - size.width / 2, y: foot.y - margin)
        let room = screen.insetBy(dx: -margin, dy: -margin)
        origin.x = max(room.minX, min(origin.x, room.maxX - size.width))
        origin.y = max(room.minY, min(origin.y, room.maxY - size.height))
        return CGRect(x: origin.x.rounded(), y: origin.y.rounded(), width: size.width, height: size.height)
    }

    mutating func moved(to frame: CGRect) { foot = CGPoint(x: frame.midX, y: frame.minY + margin) }
}
