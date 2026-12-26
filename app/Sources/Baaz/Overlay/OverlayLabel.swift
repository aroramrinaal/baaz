// The few words beside the agent's cursor, such as "Clicking Send". They go where the cursor goes.

import AppKit
import QuartzCore

@MainActor final class OverlayLabel {
    let layer = CALayer()
    private let words = CATextLayer()
    private var fading: DispatchWorkItem?
    private static let font = NSFont.systemFont(ofSize: 12, weight: .medium)

    init() {
        layer.backgroundColor = NSColor(white: 1, alpha: 0.92).cgColor
        layer.cornerCurve = .continuous
        layer.shadowColor = NSColor.black.cgColor
        layer.shadowOpacity = 0.18
        layer.shadowRadius = 6
        layer.shadowOffset = CGSize(width: 0, height: -2)
        layer.opacity = 0
        words.font = Self.font
        words.fontSize = Self.font.pointSize
        words.foregroundColor = NSColor(Palette.ink).cgColor
        words.truncationMode = .end
        layer.addSublayer(words)
    }

    /// `point` is the tip of the cursor; the label keeps inside `area`.
    func show(_ text: String, beside point: CGPoint, in area: CGRect, scale: CGFloat) {
        fading?.cancel()
        let wide = min((text as NSString).size(withAttributes: [.font: Self.font]).width.rounded(.up) + 2, 260), tall = 16.0
        let size = CGSize(width: wide + 20, height: tall + 9)
        var origin = CGPoint(x: point.x + 18, y: point.y - 20 - size.height)
        if origin.x + size.width > area.maxX { origin.x = point.x - 12 - size.width }
        if origin.y < area.minY { origin.y = point.y + 12 }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        words.string = text
        words.contentsScale = scale
        words.frame = CGRect(x: 10, y: 4, width: wide, height: tall)
        layer.cornerRadius = size.height / 2
        layer.frame = CGRect(origin: origin, size: size)
        CATransaction.commit()
        fade(to: 1, in: 0.18)
        let work = DispatchWorkItem { [weak self] in self?.fade(to: 0, in: 0.3) }
        fading = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6, execute: work)
    }

    func hide() {
        fading?.cancel()
        fade(to: 0, in: 0.12)
    }

    private func fade(to opacity: Float, in seconds: Double) {
        CATransaction.begin()
        CATransaction.setAnimationDuration(seconds)
        layer.opacity = opacity
        CATransaction.commit()
    }
}
