// The bar's window: on every space, over everything, never the active app, never in the picture.
// It is as large as what it shows; it grows at once and shrinks only after the glass has.

import AppKit
import SwiftUI

final class KeyPanel: NSPanel { override var canBecomeKey: Bool { true } }

@MainActor enum Panel {
    static let model = Model()
    private(set) static var window: KeyPanel?
    private static var placement = Placement()
    private static var placed = CGRect.zero
    private static var shrink: DispatchWorkItem?
    private static var comeBack: DispatchWorkItem?
    private static var hotKey: HotKey?

    static func run() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        open()
        MenuBar.shared.install(model)
        model.start()
        if !Permission.allGranted { WelcomeWindow.show() }
        app.run()
    }

    static func open() {
        let panel = make()
        window = panel
        home()
        panel.orderFrontRegardless()
        hotKey = HotKey { window?.isKeyWindow == true ? fold() : summon() }
    }

    /// Open the bar and put the cursor in it.
    static func summon() {
        window?.orderFrontRegardless()
        window?.makeKey()
        model.composing = true
    }

    /// Back to the orb. Work goes on; a card that is finished goes away.
    static func fold() {
        giveBackKeys()
        model.composing = false
        guard !model.busy else { return }
        model.typed = ""
        model.dismiss()
    }

    static func home() {
        placement.foot = Placement.home(in: screen)
        if let window { fit(window.frame.size) }
    }

    static func fit(_ size: CGSize) {
        guard let window, size.width > 0 else { return }
        shrink?.cancel()
        place(CGSize(width: max(size.width, window.frame.width), height: max(size.height, window.frame.height)))
        guard window.frame.size != size else { return }
        let work = DispatchWorkItem { MainActor.assumeIsolated { place(size) } }
        shrink = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: work)
    }

    /// The front app can type again only once this window has let go of the keyboard.
    static func giveBackKeys() {
        guard let window, window.isKeyWindow else { return }
        window.orderOut(nil)
        window.orderFrontRegardless()
    }

    /// The agent cannot see the bar, so what it clicks under the bar has to get through it.
    static func stepAside(for points: [CGPoint]) {
        guard let window, let top = NSScreen.screens.first?.frame.maxY else { return }
        guard points.contains(where: { window.frame.contains(CGPoint(x: $0.x, y: top - $0.y)) }) else { return }
        comeBack?.cancel()
        window.ignoresMouseEvents = true
        let work = DispatchWorkItem { MainActor.assumeIsolated { window.ignoresMouseEvents = false } }
        comeBack = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: work)
    }

    private static var screen: CGRect { (window?.screen ?? NSScreen.screens.first)?.visibleFrame ?? .zero }

    private static func place(_ size: CGSize) {
        placed = placement.frame(for: size, in: screen)
        if window?.frame != placed { window?.setFrame(placed, display: true) }
    }

    private static func make() -> KeyPanel {
        let small = Metrics.barHeight + Metrics.margin * 2
        let panel = KeyPanel(contentRect: CGRect(x: 0, y: 0, width: small, height: small), styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
        let view = NSHostingView(rootView: RootView(model: model))
        view.sizingOptions = []
        panel.contentView = view
        panel.appearance = NSAppearance(named: .aqua)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .canJoinAllApplications]
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        watch(panel)
        return panel
    }

    private static func watch(_ panel: KeyPanel) {
        let center = NotificationCenter.default
        center.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { _ in
            MainActor.assumeIsolated { if panel.frame != placed { placement.moved(to: panel.frame) } }
        }
        center.addObserver(forName: NSWindow.didResignKeyNotification, object: panel, queue: .main) { _ in
            MainActor.assumeIsolated { model.composing = false }
        }
        center.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { fit(panel.frame.size) }
        }
    }
}
