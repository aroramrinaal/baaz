// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// The marks the agent leaves on the screen: faint click rings, points, circles and arrows.
// They fade after 5 s; clear! fades everything right away.

import AppKit
import QuartzCore

@MainActor final class OverlayMarks {
    let layer = CALayer()
    var scale: CGFloat = 2
    private var drawings: [CALayer] = []

    func ring(_ c: CGPoint, n: Int) {
        for k in 0..<n {
            let l = CAShapeLayer(); l.contentsScale = scale; l.path = CGPath(ellipseIn: CGRect(x: -13, y: -13, width: 26, height: 26), transform: nil); l.position = c
            l.fillColor = NSColor(white: 1, alpha: 0.12).cgColor; l.strokeColor = NSColor(white: 1, alpha: 0.7).cgColor; l.lineWidth = 1.2; l.opacity = 0
            l.shadowColor = NSColor.black.cgColor; l.shadowOpacity = 0.35; l.shadowRadius = 1.5; l.shadowOffset = .zero; layer.addSublayer(l)
            let s = CABasicAnimation(keyPath: "transform.scale"); s.fromValue = 0.6; s.toValue = 1.15
            let o = CAKeyframeAnimation(keyPath: "opacity"); o.values = [0, 1, 0]; o.keyTimes = [0, 0.25, 1]
            let a = CAAnimationGroup(); a.animations = [s, o]; a.duration = 0.45; a.beginTime = CACurrentMediaTime() + Double(k) * 0.1; a.timingFunction = .init(name: .easeOut); a.fillMode = .backwards
            CATransaction.begin(); CATransaction.setCompletionBlock { l.removeFromSuperlayer() }; l.add(a, forKey: "ring"); CATransaction.commit()
        }
    }

    private func keep(_ l: CALayer, draw: Bool = false) {
        l.contentsScale = scale; layer.addSublayer(l); drawings.append(l)
        DispatchQueue.main.asyncAfter(deadline: .now() + Overlay.lasts) { [weak self] in
            guard let self, self.drawings.contains(where: { $0 === l }) else { return }; self.drawings.removeAll { $0 === l }
            CATransaction.begin(); CATransaction.setAnimationDuration(0.5); CATransaction.setCompletionBlock { l.removeFromSuperlayer() }; l.opacity = 0; CATransaction.commit()
        }
        if let s = l as? CAShapeLayer, draw { let a = CABasicAnimation(keyPath: "strokeEnd"); a.fromValue = 0; a.toValue = 1; a.duration = 0.3; a.timingFunction = .init(name: .easeInEaseOut); s.add(a, forKey: "draw") }
        else { let a = CABasicAnimation(keyPath: "opacity"); a.fromValue = 0; a.toValue = 1; a.duration = 0.18; l.add(a, forKey: "in") }
    }
    private func halo(_ l: CALayer) { l.shadowColor = NSColor.white.cgColor; l.shadowOpacity = 0.9; l.shadowRadius = 1.5; l.shadowOffset = .zero }
    func point(_ c: CGPoint) {
        let l = CAShapeLayer(); l.path = CGPath(ellipseIn: CGRect(x: -22, y: -22, width: 44, height: 44), transform: nil); l.position = c
        l.fillColor = Overlay.ink.withAlphaComponent(0.12).cgColor; l.strokeColor = Overlay.ink.cgColor; l.lineWidth = 2.5; halo(l); keep(l, draw: true)
    }
    func mark(_ p: CGPoint, _ q: CGPoint) {
        let r = CGRect(x: min(p.x, q.x), y: min(p.y, q.y), width: abs(p.x - q.x), height: abs(p.y - q.y)).insetBy(dx: -10, dy: -8)
        let l = CAShapeLayer(); l.path = CGPath(roundedRect: r, cornerWidth: min(14, r.height / 2), cornerHeight: min(14, r.height / 2), transform: nil)
        l.fillColor = Overlay.ink.withAlphaComponent(0.08).cgColor; l.strokeColor = Overlay.ink.cgColor; l.lineWidth = 2.5; halo(l); keep(l, draw: true)
    }
    func arrow(_ p: CGPoint, _ q: CGPoint) {
        let ang = atan2(q.y - p.y, q.x - p.x), h: CGFloat = 14, path = CGMutablePath()
        path.move(to: p); path.addLine(to: q)
        for s in [-1.0, 1.0] { path.move(to: q); path.addLine(to: CGPoint(x: q.x - h * cos(ang + s * 0.5), y: q.y - h * sin(ang + s * 0.5))) }
        let l = CAShapeLayer(); l.path = path; l.fillColor = nil; l.strokeColor = Overlay.ink.cgColor; l.lineWidth = 3; l.lineCap = .round; l.lineJoin = .round; halo(l); keep(l, draw: true)
    }

    func fade() {
        let gone = drawings; drawings = []
        CATransaction.begin(); CATransaction.setAnimationDuration(0.2); CATransaction.setCompletionBlock { gone.forEach { $0.removeFromSuperlayer() } }; gone.forEach { $0.opacity = 0 }; CATransaction.commit()
    }
}
