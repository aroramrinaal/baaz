// While the welcome window is up Baaz itself is away: no bar, no menu on it, no falcon in the menu bar.
// ⌥Space brings the welcome window forward then, and nothing is listened to.

import AppKit

@MainActor extension Panel {
    private(set) static var isAway = false

    static func withdraw() {
        guard !isAway else { return }
        fold()
        FalconMenu.shared.close()
        isAway = true
        window?.orderOut(nil)
        MenuBar.shared.isHidden = true
    }

    /// Back where it was, fading in so that it does not pop up as the welcome window goes.
    static func reappear() {
        guard isAway else { return }
        isAway = false
        MenuBar.shared.isHidden = false
        guard let window else { return }
        window.alphaValue = 0
        window.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            window.animator().alphaValue = 1
        }
    }
}
