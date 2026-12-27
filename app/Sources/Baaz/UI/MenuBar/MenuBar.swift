// Baaz in the menu bar: always there, even when the orb is out of sight. The icon tells what Baaz is doing; a click
// opens the menu, and a click on the square ends the task.

import AppKit
import SwiftUI

@MainActor final class MenuBar: NSObject {
    static let shared = MenuBar()
    private var item: NSStatusItem?
    private var changes: IconChanges?
    private var picture: IconHost?
    private weak var model: Model?
    private var isGrown = false, isTight = false
    /// Out of the menu bar while the welcome window is up.
    var isHidden = false { didSet { item?.isVisible = !isHidden } }

    func install(_ model: Model) {
        self.model = model
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(pressed)
        item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        item.isVisible = !isHidden  // said each time: macOS remembers the last one
        self.item = item

        let picture = IconHost(rootView: icon(.resting))
        picture.sizingOptions = []
        picture.autoresizingMask = [.width, .height]
        self.picture = picture
        item.button?.addSubview(picture)
        let changes = IconChanges(model)
        changes.pace.onChange = { [weak self] in self?.show($0) }
        self.changes = changes
        show(.resting)
    }

    private func icon(_ mood: IconMood, isStill: Bool = false) -> LivingIcon {
        LivingIcon(mood: mood, meter: model?.voice.meter ?? VoiceMeter(), isTight: isTight, isStill: isStill)
    }

    /// While a task goes on the icon only grows, so that the ones beside it do not move for every app.
    private func show(_ mood: IconMood) {
        guard let item, let button = item.button, let picture else { return }
        if mood == .resting { isTight = false }
        let needed = ceil(NSHostingView(rootView: icon(mood, isStill: true)).fittingSize.width), wasSeen = isSeen
        item.length = isGrown && mood.canStop && !isTight ? max(item.length, needed) : needed
        isGrown = mood.canStop && !isTight
        picture.rootView = icon(mood)
        picture.frame = button.bounds
        button.toolTip = mood.canStop ? "\(mood.words). Click the square to stop." : mood.words
        button.setAccessibilityLabel(mood.words)
        if wasSeen, !isTight, mood.isAwake { makeSureItFits() }
    }

    private var isSeen: Bool { item?.button?.window?.occlusionState.contains(.visible) == true }

    /// macOS leaves out an icon that has no room, as beside a notch. Then it does without words until the task is over.
    private func makeSureItFits() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let mood = self.changes?.pace.shown, mood.isAwake, !self.isTight, !self.isSeen else { return }
                self.isTight = true
                self.show(mood)
            }
        }
    }

    @objc private func pressed() {
        guard let item, let button = item.button, let model else { return }
        if changes?.pace.shown.canStop == true, NSApp.currentEvent?.type != .rightMouseDown, isOnSquare(NSEvent.mouseLocation) { return model.stop() }
        // It has a menu only for this click, or macOS would keep every click to itself.
        item.menu = BaazMenu.make(for: model)
        button.performClick(nil)
        item.menu = nil
    }

    /// By where the pointer is: the click itself always says the left edge of the icon.
    private func isOnSquare(_ point: NSPoint) -> Bool {
        guard let button = item?.button, let window = button.window else { return false }
        var square = window.convertToScreen(button.convert(button.bounds, to: nil)).insetBy(dx: 0, dy: -6)
        square.origin.x = square.maxX - IconStyle.stopReach
        square.size.width = IconStyle.stopReach + 6
        return square.contains(point)
    }
}
