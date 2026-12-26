// The falcon's right-click menu: what is in it, which row is lit, and the window it is shown in.
// It has a window of its own because the folded bar's is no bigger than the falcon.

import AppKit
import SwiftUI

@MainActor final class FalconMenu: ObservableObject {
    static let shared = FalconMenu()

    @Published private(set) var isOpen = false
    @Published var lit: MenuChoice.ID?
    private(set) var choices: [MenuChoice] = []
    private(set) var root = UnitPoint.bottomLeading
    /// Where each row is, from the top left of the glass.
    var rows: [MenuChoice.ID: CGRect] = [:]
    /// What it opens beside: the bar.
    weak var bar: NSView?

    private var window: KeyPanel?
    private var glass = CGRect.zero
    private var events: MenuEvents?
    private var putAway: DispatchWorkItem?

    func toggle() { isOpen ? close() : open() }

    func open() {
        guard !isOpen, let bar, let home = bar.window, let screen = home.screen ?? NSScreen.main else { return }
        putAway?.cancel()
        choices = MenuChoice.all(for: Panel.model)
        lit = nil
        rows = [:]

        let view = NSHostingView(rootView: MenuCard(menu: self))
        let size = view.fittingSize, margin = Metrics.margin
        view.sizingOptions = []  // only now: without them there is no fitting size
        let placement = MenuPlacement(
            CGSize(width: size.width - margin * 2, height: size.height - margin * 2),
            by: home.convertToScreen(bar.convert(bar.bounds, to: nil)), in: screen.visibleFrame
        )
        glass = placement.glass
        root = placement.root

        let window = window ?? makeWindow(size)
        self.window = window
        window.contentView = view
        window.setFrame(glass.insetBy(dx: -margin, dy: -margin), display: true)
        window.ignoresMouseEvents = false
        view.layoutSubtreeIfNeeded()
        window.orderFrontRegardless()
        // The bar keeps the keyboard if it has it. While Baaz works, the app it types into does.
        if !home.isKeyWindow, !Panel.model.busy { window.makeKey() }
        events = MenuEvents(self)
        isOpen = true
    }

    func close() {
        guard isOpen else { return }
        isOpen = false
        lit = nil
        events?.stop()
        events = nil
        window?.ignoresMouseEvents = true
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.window?.orderOut(nil) } }
        putAway = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: work)
    }

    func choose(_ id: MenuChoice.ID) {
        guard isOpen, let choice = choices.first(where: { $0.id == id }) else { return }
        close()
        choice.act()
    }

    /// Going to another app takes the keyboard from the menu, and that closes it too.
    private func makeWindow(_ size: CGSize) -> KeyPanel {
        let window = KeyPanel.floating(size)
        NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: window, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
        return window
    }

    /// Light the next row, or the one before, around the ends.
    func step(_ by: Int) {
        guard !choices.isEmpty else { return }
        let now = choices.firstIndex { $0.id == lit } ?? (by > 0 ? -1 : choices.count)
        lit = choices[(now + by + choices.count) % choices.count].id
    }

    func contains(_ point: CGPoint) -> Bool { glass.contains(point) }

    func row(at point: CGPoint) -> MenuChoice.ID? {
        let inside = CGPoint(x: point.x - glass.minX, y: glass.maxY - point.y)
        return rows.first { $0.value.contains(inside) }?.key
    }
}
