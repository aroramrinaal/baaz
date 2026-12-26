// The falcon for the menu bar: one colour, which macOS picks to suit the bar.
// The eye is a hole and the cheek is faint, so the head still reads at 18 points.

import AppKit
import SwiftUI

enum FalconGlyph {
    static func image(size: CGFloat = 18) -> NSImage {
        let image = NSImage(size: CGSize(width: size, height: size), flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            func fill(_ part: FalconPart, _ strength: CGFloat = 1) {
                context.setFillColor(gray: 0, alpha: strength)
                context.addPath(part.path(in: rect).cgPath)
                context.fillPath()
            }
            fill(.plumage, 0.3)
            fill(.hood)
            fill(.beak)
            context.setBlendMode(.clear)
            fill(.iris)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Baaz"
        return image
    }
}
