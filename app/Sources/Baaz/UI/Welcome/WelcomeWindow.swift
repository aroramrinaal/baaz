// The welcome window: the tour the first time Baaz is opened, then what Baaz needs. Later it is shown
// at start while something is missing, and from the menu. While it is up, Baaz itself is away.

import AppKit
import SwiftUI

@MainActor enum WelcomeWindow {
    private static var window: NSWindow?
    private static var closing: NSObjectProtocol?

    /// `touring` starts with the tour. A window that is already up comes forward on the page it is on.
    static func show(touring: Bool = false) {
        let window = window ?? make(touring: touring)
        self.window = window
        Panel.withdraw()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    private static func make(touring: Bool) -> NSWindow {
        let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        let view = NSHostingView(rootView: WelcomeFlow(touring: touring) { window.close(); Panel.summon() })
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
        closing = NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) { _ in
            MainActor.assumeIsolated { closed() }
        }
        return window
    }

    /// Baaz comes back, and the window is let go: the next one starts afresh, and nothing in this
    /// one goes on playing out of sight.
    private static func closed() {
        closing.map(NotificationCenter.default.removeObserver)
        closing = nil
        let old = window
        window = nil
        Panel.reappear()
        DispatchQueue.main.async { old?.contentView = nil }  // once it has finished closing
    }
}
