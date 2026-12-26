// Names for controls that have none of their own: the words beside them, as people read them. A switch
// in a settings page is only "switch" to accessibility, while "Date" stands to the left of it.

import CoreGraphics

struct Captions {
    struct Text { let words: String, frame: CGRect, layer: String }
    private static let farthest = 520.0

    let texts: [Text]

    /// The nearest words on the same line to the left, or else to the right for a checkbox, or else just above.
    func name(for control: Control) -> String {
        let frame = control.frame, near = texts.filter { $0.layer == control.layer }
        let line = near.filter { $0.frame.minY < frame.maxY + 4 && $0.frame.maxY > frame.minY - 4 }
        let left = line.filter { $0.frame.maxX <= frame.minX + 4 && frame.minX - $0.frame.maxX < Self.farthest }
        // Of two lines beside a switch, the upper one is its name.
        if let best = left.min(by: { (abs($0.frame.maxX - frame.minX) / 40, $0.frame.minY) < (abs($1.frame.maxX - frame.minX) / 40, $1.frame.minY) }) {
            let column = left.filter { abs($0.frame.minX - best.frame.minX) < 6 }
            return (column.min { $0.frame.minY < $1.frame.minY } ?? best).words
        }
        if Control.toggles.contains(control.role), let right = line.filter({ $0.frame.minX >= frame.maxX - 4 && $0.frame.minX - frame.maxX < 40 }).min(by: { $0.frame.minX < $1.frame.minX }) { return right.words }
        let above = near.filter { $0.frame.maxY <= frame.minY + 2 && frame.minY - $0.frame.maxY < 26 && $0.frame.maxX > frame.minX && $0.frame.minX < frame.maxX }
        return above.max { $0.frame.maxY < $1.frame.maxY }?.words ?? ""
    }
}
