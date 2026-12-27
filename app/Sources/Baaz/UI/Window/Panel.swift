// The bar's window as a place: it grows at once and shrinks only after the glass has,
// and it watches its own moves, keys and screen changes.

import AppKit
import SwiftUI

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
        // The tour needs nothing, so it is up at once. What else is missing is known for sure only once the
        // key has been looked for; if something is missing already, Baaz stays away until then, so that
        // the falcon does not show up only to step aside.
        let tour = TourMemory.isDue(), offer = Permission.shouldOfferMicrophone()
        if tour { WelcomeWindow.show(touring: true) } else if offer || !Permission.allNeededGranted(besides: .key) { withdraw() }
        open()
        MenuBar.shared.install(model)
        EditMenu.install()
        model.start()
        Task {
            _ = await SarvamKey.find()
            if !tour, !Permission.allNeededGranted || offer { WelcomeWindow.show() }
            // Started now, so that the first words do not wait for it.
            if Permission.key.isGranted, Permission.microphone.isGranted { Task.detached { _ = try? await Brain.shared.find() } }
            // For trying things out: `--ask "Safari kholo"` asks as if it had been typed.
            // `--then "…"` asks for one more thing once that has ended.
            if let request = Arguments.value("ask") { model.typed = request; model.send() }
            if let next = Arguments.value("then") {
                while model.run?.outcome == nil { try? await Task.sleep(for: .milliseconds(200)) }
                try? await Task.sleep(for: .seconds(2))
                model.typed = next
                model.send()
            }
        }
        app.run()
    }

    static func open() {
        let panel = KeyPanel.make(model: model)
        watch(panel)
        window = panel
        home()
        if !isAway { panel.orderFrontRegardless() }
        // Held, ⌥Space listens, and the keyboard stays with the app in front. Tapped, it opens the bar.
        model.voice.onTap = { window?.isKeyWindow == true ? fold() : summon() }
        hotKey = HotKey(pressed: { isAway ? WelcomeWindow.show() : listen() }, released: { model.voice.release() })
    }

    private static func listen() {
        FalconMenu.shared.close()
        model.voice.press()
    }

    /// Open the bar and put the cursor in it.
    static func summon() {
        guard !isAway else { return WelcomeWindow.show() }
        FalconMenu.shared.close()
        window?.orderFrontRegardless()
        window?.makeKey()
        model.composing = true
    }

    /// Back to the orb. Work goes on; a card that is finished goes away.
    static func fold() {
        giveBackKeys()
        model.voice.cancel()
        model.composing = false
        guard !model.busy else { return }
        model.typed = ""
        model.dismiss()
    }

    static func home() {
        placement.foot = Placement.home(in: screen)
        if let window { fit(window.frame.size) }
    }

    static func fit(_ glass: CGSize) {
        guard let window, glass.width > 0 else { return }
        // An even width, or the middle of the window would shiver by half a point as the bar opens.
        let size = CGSize(width: (glass.width / 2).rounded(.up) * 2, height: glass.height.rounded(.up))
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
    /// True when it was in the way. Without a flush and a moment to wait, the card itself still took the click.
    static func stepAside(for points: [CGPoint]) -> Bool {
        guard let window, let top = NSScreen.screens.first?.frame.maxY else { return false }
        let points = points.map { CGPoint(x: $0.x, y: top - $0.y) }
        if points.contains(where: FalconMenu.shared.contains) { FalconMenu.shared.close() }
        guard points.contains(where: window.frame.contains) else { return false }
        comeBack?.cancel()
        window.ignoresMouseEvents = true
        CATransaction.flush()
        let work = DispatchWorkItem { MainActor.assumeIsolated { window.ignoresMouseEvents = false } }
        comeBack = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
        return true
    }

    private static var screen: CGRect { (window?.screen ?? NSScreen.screens.first)?.visibleFrame ?? .zero }

    private static func place(_ size: CGSize) {
        placed = placement.frame(for: size, in: screen)
        if window?.frame != placed { window?.setFrame(placed, display: true) }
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
            MainActor.assumeIsolated {
                FalconMenu.shared.close()
                fit(panel.frame.size)
            }
        }
    }
}
