// Where the menu opens: beside the falcon while the bar is folded, above the bar while it is open,
// and on the other side when there is no room. It grows out of the falcon wherever it lands.

import SwiftUI

struct MenuPlacement {
    /// The menu's glass, in AppKit's coordinates.
    let glass: CGRect
    /// The point of the glass nearest to the falcon.
    let root: UnitPoint

    private static let gap: CGFloat = 8

    init(_ size: CGSize, by bar: CGRect, in screen: CGRect) {
        let room = screen.insetBy(dx: Self.gap, dy: Self.gap)
        let isFolded = bar.width < bar.height * 1.5
        let first, second: CGPoint
        if isFolded {
            // Level with the falcon, or standing on the same line as it when that would be too low.
            let middle = bar.midY - size.height / 2
            let y = middle >= room.minY ? middle : bar.minY
            first = CGPoint(x: bar.maxX + Self.gap, y: y)
            second = CGPoint(x: bar.minX - Self.gap - size.width, y: y)
        } else {
            first = CGPoint(x: bar.minX, y: bar.maxY + Self.gap)
            second = CGPoint(x: bar.minX, y: bar.minY - Self.gap - size.height)
        }
        let fits = isFolded ? first.x + size.width <= room.maxX : first.y + size.height <= room.maxY
        var origin = fits ? first : second
        origin.x = max(room.minX, min(origin.x, room.maxX - size.width)).rounded()
        origin.y = max(room.minY, min(origin.y, room.maxY - size.height)).rounded()
        glass = CGRect(origin: origin, size: size)

        let falcon = CGPoint(x: bar.minX + Metrics.barHeight / 2, y: bar.midY)
        root = UnitPoint(
            x: max(0, min(1, (falcon.x - glass.minX) / size.width)),
            y: max(0, min(1, (glass.maxY - falcon.y) / size.height))
        )
    }
}
