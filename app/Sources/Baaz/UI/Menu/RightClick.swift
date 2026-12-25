// Hears a right-click, or a Control-click, on the bar and opens the falcon's menu.
// SwiftUI has no gesture for it. Every other event goes through to what is underneath,
// and so does a right-click on the words being typed, which have their own menu.

import AppKit
import SwiftUI

struct RightClick: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = RightClickView()
        FalconMenu.shared.bar = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}

private final class RightClickView: NSView {
    private var isLookingUnder = false

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard !isLookingUnder, let event = NSApp.currentEvent, event.opensMenu, super.hitTest(point) != nil else { return nil }
        return isOverWords(event) ? nil : self
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func rightMouseDown(with event: NSEvent) { FalconMenu.shared.toggle() }
    override func mouseDown(with event: NSEvent) { FalconMenu.shared.toggle() }

    private func isOverWords(_ event: NSEvent) -> Bool {
        isLookingUnder = true
        defer { isLookingUnder = false }
        let under = window?.contentView?.hitTest(event.locationInWindow)
        return under is NSText || under is NSTextField
    }
}

private extension NSEvent {
    var opensMenu: Bool { type == .rightMouseDown || type == .leftMouseDown && modifierFlags.contains(.control) }
}
