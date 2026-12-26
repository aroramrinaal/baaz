// The app has no menu bar of its own to see, but ⌘V, ⌘C and the like reach a text field only through one.

import AppKit

@MainActor enum EditMenu {
    static func install() {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        let all = NSMenu(), first = NSMenuItem(), item = NSMenuItem()
        first.submenu = NSMenu()  // macOS takes the first one for the app's own menu
        item.submenu = edit
        all.items = [first, item]
        NSApp.mainMenu = all
    }
}
