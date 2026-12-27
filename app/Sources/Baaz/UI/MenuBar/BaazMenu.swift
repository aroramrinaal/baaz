// The menu under the falcon in the menu bar, three things and no more. Asking and stopping share a place, since only
// one of them is of use at a time. What else there is stands in the orb's own menu.

import AppKit

@MainActor enum BaazMenu {
    static func make(for model: Model) -> NSMenu {
        let menu = NSMenu()
        if model.busy {
            menu.addItem(MenuItem("Stop", symbol: "stop.fill", key: "\u{1B}") { model.stop() })
        } else {
            menu.addItem(MenuItem("Ask Baaz", symbol: "text.bubble", key: " ", holding: .option) { Panel.summon() })
        }
        menu.addItem(MenuItem("Permissions…", symbol: "hand.raised") { WelcomeWindow.show() })
        menu.addItem(.separator())
        menu.addItem(MenuItem("Quit Baaz", symbol: "power", key: "q", holding: .command) { NSApp.terminate(nil) })
        return menu
    }
}
