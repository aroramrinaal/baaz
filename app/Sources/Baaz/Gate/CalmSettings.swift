// The pages of System Settings on which a wrong press costs nothing but pressing it again: the Dock, sounds,
// colours, notifications. There nothing is worth a question. On every other page, such as Privacy & Security,
// Users, Network, Sharing under General or the Lock Screen, the brain still rates each press, and so it does when
// the page has a name in a language that is not known here.

import AppKit
import ApplicationServices

enum CalmSettings {
    static let app = "com.apple.systempreferences"
    private static let pages: Set<String> = ["appearance", "desktop & dock", "displays", "menu bar", "wallpaper", "screen saver", "notifications", "sound", "keyboard", "mouse", "trackpad"]
    /// These choose what is shown, here and in the sidebar.
    private static let rows: Set<String> = ["AXRow", "AXCell"]

    static func isHarmless(_ deed: Deed, at place: Place) -> Bool {
        guard place.app.lowercased() == app else { return false }
        if case .press("click") = deed, rows.contains(place.spot.role), place.dialog.isEmpty { return true }
        // While something is searched for, the sidebar holds what was found, and only the title tells the page.
        return pages.contains(place.section.lowercased()) || pages.contains(place.window.lowercased())
    }

    /// The row chosen in the sidebar, which also tells where a page within a page belongs. No page above may have
    /// the title of one in Privacy & Security, as "Accessibility" has.
    /// Only on Reach's queue.
    static func section(of window: AXUIElement) -> String {
        guard let sidebar = outline(in: window, depth: 0), let row = AXRead.elements(AXRead.value(sidebar, "AXSelectedRows")).first else { return "" }
        return ControlWalk.innerText(AXRead.elements(AXRead.value(row, "AXChildren"))) ?? ""
    }

    /// A row that is chosen already opens nothing when it is clicked, also when another page has come up since.
    static func isChosen(_ row: Control) -> Bool {
        NSRunningApplication(processIdentifier: AXRead.pid(row.element))?.bundleIdentifier == app && AXRead.value(row.element, "AXSelected") as? Bool == true
    }

    static let chosen = "This row was chosen already, so the click opened nothing. If its page is not the one in front, click another row first and then this one."

    private static func outline(in element: AXUIElement, depth: Int) -> AXUIElement? {
        if AXRead.text(AXRead.value(element, "AXRole")) == "AXOutline" { return element }
        guard depth < 9 else { return nil }
        for child in AXRead.elements(AXRead.value(element, "AXChildren")).prefix(12) { if let found = outline(in: child, depth: depth + 1) { return found } }
        return nil
    }
}
