// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// Notes the agent leaves on the screen: glass panels placed near the action, closed by the user or clear!.
// A note stays until it is closed; closing fades it out before taking it off the screen.

import AppKit
import SwiftUI

@MainActor final class OverlayNotes {
    private var panels: [NSPanel] = []

    func note(_ g: CGPoint, _ text: String, in area: CGRect) {
        var close: () -> Void = {}
        let note = NoteView(text: text) { close() }, s = Self.size(of: note), top = NSScreen.screens[0].frame.height
        let v = NSHostingView(rootView: note)
        v.sizingOptions = []  // or the window grows to fit a note as narrow as it can go
        var o = CGPoint(x: g.x - 6, y: top - g.y + 6 - s.height)
        if g.x - 6 + s.width > area.maxX { o.x = g.x + 6 - s.width }; if g.y - 6 + s.height > area.maxY { o.y = top - g.y - 6 }
        let p = NSPanel(contentRect: CGRect(origin: o, size: s), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.appearance = NSAppearance(named: .aqua); p.contentView = v; p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.level = .screenSaver; p.hidesOnDeactivate = false; p.becomesKeyOnlyIfNeeded = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]; p.alphaValue = 0; p.orderFrontRegardless(); panels.append(p)
        NSAnimationContext.runAnimationGroup { $0.duration = 0.18; p.animator().alphaValue = 1 }
        close = { [weak self, weak p] in guard let p else { return }; self?.panels.removeAll { $0 === p }; NSAnimationContext.runAnimationGroup({ $0.duration = 0.15; p.animator().alphaValue = 0 }, completionHandler: { p.orderOut(nil) }) }
    }

    /// As wide as its text up to the note's limit, then as tall as the text is once wrapped to that.
    static func size(of note: NoteView) -> CGSize {
        let width = NSHostingView(rootView: note).fittingSize.width.rounded(.up)
        return NSHostingController(rootView: note).sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
    }

    func clear() {
        let n = panels; panels = []; n.forEach { $0.orderOut(nil) }
    }
}
