// What a menu listens to while it is open: arrows, Return and Esc, a click anywhere else, and
// the press that opened it, which can be held, dragged to a row and let go there.

import AppKit
import Carbon.HIToolbox

@MainActor final class MenuEvents {
    private unowned let menu: FalconMenu
    private var monitors: [Any] = []
    private var isHeld = NSEvent.pressedMouseButtons != 0

    init(_ menu: FalconMenu) {
        self.menu = menu
        let ours: NSEvent.EventTypeMask = [.keyDown, .leftMouseDown, .rightMouseDown, .leftMouseDragged, .rightMouseDragged, .leftMouseUp, .rightMouseUp]
        monitors.append(NSEvent.addLocalMonitorForEvents(matching: ours) { [weak self] event in
            MainActor.assumeIsolated { self?.take(event) ?? true } ? event : nil
        } as Any)
        monitors.append(NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] event in
            // Baaz clicking at its work is no reason to shut the menu on the user.
            guard event.cgEvent?.getIntegerValueField(.eventSourceUserData) != Hands.mark else { return }
            MainActor.assumeIsolated { self?.menu.close() }
        } as Any)
    }

    func stop() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
    }

    /// Whether the event may go on to where it was headed.
    private func take(_ event: NSEvent) -> Bool {
        switch event.type {
        case .keyDown:
            press(Int(event.keyCode))
            return false
        case .leftMouseDown, .rightMouseDown:
            if menu.contains(event.place) { return true }
            menu.close()
            // A second right-click on the falcon only closes the menu.
            return event.type == .leftMouseDown && !event.modifierFlags.contains(.control)
        case .leftMouseDragged, .rightMouseDragged:
            if isHeld { menu.lit = menu.row(at: event.place) }
            return true
        default:
            if isHeld, let row = menu.row(at: event.place) { menu.choose(row) }
            isHeld = false
            return true
        }
    }

    private func press(_ key: Int) {
        switch key {
        case kVK_DownArrow: menu.step(1)
        case kVK_UpArrow: menu.step(-1)
        case kVK_Return, kVK_ANSI_KeypadEnter, kVK_Space: if let lit = menu.lit { menu.choose(lit) }
        case kVK_Escape: menu.close()
        default: break
        }
    }
}

private extension NSEvent {
    /// Where it happened on the screen.
    var place: CGPoint { window?.convertPoint(toScreen: locationInWindow) ?? locationInWindow }
}
