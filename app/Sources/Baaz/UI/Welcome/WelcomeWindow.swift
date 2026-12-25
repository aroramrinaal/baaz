// The welcome window: shown at start while something is missing, and from the menu.

import AppKit
import SwiftUI

@MainActor enum WelcomeWindow {
    private static var window: NSWindow?

    static func show() {
        let window = window ?? make()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    private static func make() -> NSWindow {
        let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        let view = NSHostingView(rootView: WelcomeView { window.close(); Panel.summon() })
        view.safeAreaRegions = []  // the sky goes under the title bar
        window.contentView = view
        window.appearance = NSAppearance(named: .aqua)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.title = "Welcome to Baaz"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.setContentSize(view.fittingSize)
        window.center()
        return window
    }
}
