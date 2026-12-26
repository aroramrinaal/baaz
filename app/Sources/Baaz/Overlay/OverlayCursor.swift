// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// The agent's cursor: a small amber arrowhead that glides to its action and fades when idle.
// Busy sessions keep it visible longer; reset cancels the idle fade.

import AppKit
import QuartzCore

@MainActor final class OverlayCursor {
    let layer = CAShapeLayer()
    var glide = 0.15
    var busy = false
    private var shown = false
    var isShown: Bool { shown }
    private var idle: DispatchWorkItem?

    init() {
        let a = CGMutablePath(); a.move(to: .zero); a.addLine(to: CGPoint(x: 6.6, y: -17.5)); a.addLine(to: CGPoint(x: 8.9, y: -8.9)); a.addLine(to: CGPoint(x: 17.5, y: -6.6)); a.closeSubpath()
        layer.path = a; layer.fillColor = NSColor(Palette.amber).cgColor; layer.strokeColor = NSColor.white.cgColor; layer.lineWidth = 1.8; layer.lineJoin = .round
        layer.shadowColor = NSColor.black.cgColor; layer.shadowOpacity = 0.3; layer.shadowRadius = 2.5; layer.shadowOffset = CGSize(width: 0, height: -1); layer.opacity = 0
    }

    func go(_ g: CGPoint, slow: Bool = false) {
        idle?.cancel(); let first = !shown; shown = true
        CATransaction.begin(); CATransaction.setAnimationDuration(first ? 0 : slow ? glide * 2 : glide); CATransaction.setAnimationTimingFunction(.init(controlPoints: 0.25, 0.8, 0.25, 1))
        layer.position = g; CATransaction.commit()
        if first { CATransaction.begin(); CATransaction.setAnimationDuration(0.12); layer.opacity = 1; CATransaction.commit() }
        rest()
    }

    func rest() {
        idle?.cancel(); guard shown else { return }
        let w = DispatchWorkItem { [weak self] in guard let self else { return }; self.shown = false; CATransaction.begin(); CATransaction.setAnimationDuration(0.35); self.layer.opacity = 0; CATransaction.commit() }
        idle = w; DispatchQueue.main.asyncAfter(deadline: .now() + (busy ? Overlay.lasts : 2), execute: w)
    }

    func reset() { idle?.cancel(); shown = false; layer.opacity = 0 }
}
