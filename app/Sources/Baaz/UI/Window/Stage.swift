// What the bar and its cards stand on. The stage never changes size: the window is only an opening
// onto the bottom middle of it. So when the window grows to make room for a card, nothing in it
// has moved, and the bar stays exactly where it is.

import AppKit

final class Stage: NSView {
    private static let size = CGSize(width: Metrics.barWidth + Metrics.margin * 2, height: 3000)  // taller than any screen
    private let scene: NSView

    init(_ scene: NSView) {
        self.scene = scene
        super.init(frame: .zero)
        addSubview(scene)
        settle()
    }

    required init?(coder: NSCoder) { nil }

    override func resizeSubviews(withOldSize oldSize: NSSize) { settle() }

    private func settle() {
        scene.frame = CGRect(origin: CGPoint(x: (bounds.width - Self.size.width) / 2, y: 0), size: Self.size)
    }
}
