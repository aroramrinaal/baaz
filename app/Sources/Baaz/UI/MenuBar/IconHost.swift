// Holds the living icon inside the menu bar's button. Clicks go through it to the button, which tells what they mean.

import AppKit
import SwiftUI

final class IconHost: NSHostingView<LivingIcon> {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
