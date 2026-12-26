// The falcon in the menu bar: always there, even when the orb is out of sight.

import AppKit

@MainActor final class MenuBar: NSObject, NSMenuDelegate {
    static let shared = MenuBar()
    private var item: NSStatusItem?
    private weak var model: Model?
    /// Out of the menu bar while the welcome window is up.
    var isHidden = false { didSet { item?.isVisible = !isHidden } }

    func install(_ model: Model) {
        self.model = model
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = FalconGlyph.image()
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        item.isVisible = !isHidden  // said each time: macOS remembers the last one
        self.item = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        guard let model else { return }
        let ask = add("Ask Baaz", #selector(ask), to: menu)
        ask.keyEquivalent = " "
        ask.keyEquivalentModifierMask = .option
        if model.busy { add("Stop", #selector(stop), to: menu) }
        if model.state != .off { add("Pause: Stop Watching the Screen", #selector(pause), to: menu) }
        menu.addItem(.separator())
        add("Permissions…", #selector(permissions), to: menu)
        menu.addItem(.separator())
        add("Quit Baaz", #selector(quit), to: menu).keyEquivalent = "q"
    }

    @discardableResult private func add(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        menu.addItem(item)
        return item
    }

    @objc private func ask() { Panel.summon() }
    @objc private func stop() { model?.stop() }
    @objc private func pause() { model?.pause() }
    @objc private func permissions() { WelcomeWindow.show() }
    @objc private func quit() { NSApp.terminate(nil) }
}
