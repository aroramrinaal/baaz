// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// On top of the screen, for the user only: capture leaves out its windows; clicks go through.
// The agent's cursor (a small amber arrowhead) glides to its action with a faint ring on click;
// point!, mark! and arrow! fade after 5 s; note! stays until the user closes it or clear!.

import AppKit
import QuartzCore
import SwiftUI

@MainActor final class Overlay {
    static let shared = Overlay()
    static let ink = NSColor(Palette.amber)
    static let lasts = 5.0
    var glide: Double {
        get { cursor.glide }
        set { cursor.glide = newValue }
    }

    private var panel: NSPanel?, area = CGRect.zero, scale: CGFloat = 2
    private let host = CALayer(), root = CALayer()
    private let cursor = OverlayCursor()
    private let marks = OverlayMarks()
    private let notes = OverlayNotes()
    private let label = OverlayLabel()

    func cover(_ r: CGRect) {
        guard r.width > 1 else { return }
        if panel == nil { build() }
        if r != area {
            area = r; let top = NSScreen.screens[0].frame.height, f = CGRect(x: r.minX, y: top - r.maxY, width: r.width, height: r.height)
            panel!.setFrame(f, display: false); scale = NSScreen.screens.first { $0.frame.intersects(f) }?.backingScaleFactor ?? 2
            marks.scale = scale
            CATransaction.begin(); CATransaction.setDisableActions(true); root.frame = CGRect(origin: .zero, size: r.size); marks.layer.frame = root.bounds; cursor.layer.contentsScale = scale; CATransaction.commit()
        }
        panel!.orderFrontRegardless()
    }

    private func build() {
        let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.ignoresMouseEvents = true; p.level = .screenSaver; p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let v = NSView(); v.layer = host; v.wantsLayer = true; host.addSublayer(root); p.contentView = v; panel = p
        root.addSublayer(marks.layer); root.addSublayer(label.layer); root.addSublayer(cursor.layer)
    }
    private func local(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x - area.minX, y: area.maxY - p.y) }

    func working(_ on: Bool) { guard panel != nil, on != cursor.busy else { return }; cursor.busy = on; cursor.rest() }

    func act(_ name: String, _ p: [CGPoint], _ text: String) {
        guard panel != nil else { return }
        switch name {
        case "click", "double", "triple", "right", "middle", "mousedown": if let q = p.first { go(q); marks.ring(local(q), n: ["double": 2, "triple": 3][name] ?? 1) }
        case "move", "mouseup", "scroll": if let q = p.first { go(q) }
        case "drag": if p.count == 2 { go(p[0]); DispatchQueue.main.asyncAfter(deadline: .now() + glide) { self.go(p[1], slow: true) } }
        case "point": if let q = p.first { go(q); marks.point(local(q)) }
        case "note": if let q = p.first { go(q); notes.note(q, text, in: area) }
        case "mark": if p.count == 2 { marks.mark(local(p[0]), local(p[1])) }
        case "arrow": if p.count == 2 { marks.arrow(local(p[0]), local(p[1])) }
        case "clear": clear()
        default: break
        }
    }

    /// Glide to where a local step is about to press, and say so. The cursor sets out from the user's own.
    func lead(to point: CGPoint, saying text: String) {
        guard panel != nil, area.contains(point) else { return }
        if !cursor.isShown, let from = CGEvent(source: nil)?.location, area.contains(from) {
            go(from)
            CATransaction.flush()  // or the two moves would become one
        }
        cursor.go(local(point), slow: true)
        label.show(text, beside: local(point), in: root.bounds, scale: scale)
    }

    private func go(_ g: CGPoint, slow: Bool = false) {
        cursor.go(local(g), slow: slow)
    }

    func clear() { notes.clear(); marks.fade() }
    /// Quiet for now, with everything that was drawn for the user left where it is.
    func rest() { cursor.busy = false; label.hide() }
    func reset() { cursor.busy = false; clear(); label.hide(); cursor.reset() }
}
