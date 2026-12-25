// The bar's window: on every space, over everything, never the active app, never in the picture.
// It hosts RootView and knows how to make itself at the size of the orb.

import AppKit
import SwiftUI

final class KeyPanel: NSPanel { override var canBecomeKey: Bool { true } }

@MainActor extension KeyPanel {
    static func make(model: Model) -> KeyPanel {
        let small = Metrics.barHeight + Metrics.margin * 2
        let panel = KeyPanel(contentRect: CGRect(x: 0, y: 0, width: small, height: small), styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
        let view = NSHostingView(rootView: RootView(model: model))
        view.sizingOptions = []
        panel.contentView = Stage(view)
        panel.appearance = NSAppearance(named: .aqua)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .canJoinAllApplications]
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none  // or it fades out and in each time it gives back the keyboard
        panel.becomesKeyOnlyIfNeeded = true
        return panel
    }
}
