import AppKit
import SwiftUI

final class KeyPanel: NSPanel { override var canBecomeKey: Bool { true } }

/// The pill's window: as large as the pill, at the top in the middle, on every space, and never in the
/// picture sent.
@MainActor enum Panel {
    static let model = Model()
    static var window: KeyPanel?
    /// The pill's place: the middle of its top edge, which stays where it is while it grows and shrinks.
    private static var anchor = CGPoint.zero
    private static var shrink: DispatchWorkItem?

    static func run() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let panel = make()
        panel.orderFrontRegardless()
        model.start()
        app.run()
    }

    private static func make() -> KeyPanel {
        let panel = KeyPanel(contentRect: .init(x: 0, y: 0, width: 278, height: 68), styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
        let view = NSHostingView(rootView: Pill(model: model))
        view.sizingOptions = []
        panel.contentView = view
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .canJoinAllApplications]
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.appearance = NSAppearance(named: .darkAqua)
        window = panel
        home()
        NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { _ in
            MainActor.assumeIsolated { anchor = CGPoint(x: panel.frame.midX, y: panel.frame.maxY) }
        }
        return panel
    }

    static func home() {
        let screen = NSScreen.screens[0].visibleFrame
        anchor = CGPoint(x: screen.midX, y: screen.maxY - 2)
        if let window { fit(window.frame.size) }
    }

    /// The window as large as what is in it, no larger (around it, clicks go to what is below), its top
    /// edge where it was. It grows at once, and shrinks only once the pill has: smaller at once, it would cut the pill.
    static func fit(_ size: CGSize) {
        guard let window else { return }
        shrink?.cancel()
        func set(_ s: CGSize) {
            let frame = CGRect(x: (anchor.x - s.width / 2).rounded(), y: (anchor.y - s.height).rounded(), width: s.width, height: s.height)
            if window.frame != frame { window.setFrame(frame, display: true) }
        }
        let now = CGSize(width: max(size.width, window.frame.width), height: max(size.height, window.frame.height))
        set(now)
        if now != size {
            let work = DispatchWorkItem { MainActor.assumeIsolated { set(size) } }
            shrink = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
        }
    }

    /// After typing into the pill, the keyboard goes back to the app in front (where the agent types next).
    static func giveBackKeys() {
        guard let window, window.isKeyWindow else { return }
        window.orderOut(nil)
        window.orderFrontRegardless()
    }
}
