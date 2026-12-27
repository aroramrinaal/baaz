// A choice in a menu of macOS, with its symbol and what it does.

import AppKit

final class MenuItem: NSMenuItem {
    private let act: @MainActor () -> Void

    init(_ title: String, symbol: String, key: String = "", holding: NSEvent.ModifierFlags = [], act: @escaping @MainActor () -> Void) {
        self.act = act
        super.init(title: title, action: #selector(chosen), keyEquivalent: key)
        keyEquivalentModifierMask = holding
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        target = self
    }

    required init(coder: NSCoder) { fatalError("not made from a file") }

    @objc private func chosen() { MainActor.assumeIsolated { act() } }
}
