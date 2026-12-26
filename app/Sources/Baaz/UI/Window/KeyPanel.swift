// The window the bar and its menu float in: on every space, over everything, never the active app,
// never in the picture. The bar's hosts RootView and starts at the size of the orb.

import AppKit
import SwiftUI

final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }

    /// Baaz's own clicks and keys count for nothing here, so that only the user can answer its questions.
    override func sendEvent(_ event: NSEvent) {
        if event.cgEvent?.getIntegerValueField(.eventSourceUserData) == Hands.mark { return }
        super.sendEvent(event)
    }
}

@MainActor extension KeyPanel {
    static func make(model: Model) -> KeyPanel {
        let small = Metrics.barHeight + Metrics.margin * 2
        let panel = floating(CGSize(width: small, height: small))
        let view = NSHostingView(rootView: RootView(model: model))
        view.sizingOptions = []
        panel.contentView = Stage(view)
        panel.isMovableByWindowBackground = true
        panel.becomesKeyOnlyIfNeeded = true
        return panel
    }

    static func floating(_ size: CGSize) -> KeyPanel {
        let panel = KeyPanel(contentRect: CGRect(origin: .zero, size: size), styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
        panel.appearance = NSAppearance(named: .aqua)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .canJoinAllApplications]
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none  // or it fades out and in each time it gives back the keyboard
        return panel
    }
}
