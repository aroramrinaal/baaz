// The keys in the top row that are no letters: play, next, brightness. macOS hands them to whichever app
// is playing, or to the screen, and tells nobody whether it worked.

import AppKit

enum SpecialKey: Int {
    case brighter = 2, darker = 3, play = 16, next = 17, previous = 18

    @MainActor func press() {
        for down in [true, false] {
            let event = NSEvent.otherEvent(
                with: .systemDefined, location: .zero, modifierFlags: NSEvent.ModifierFlags(rawValue: down ? 0xA00 : 0xB00), timestamp: 0, windowNumber: 0, context: nil,
                subtype: 8, data1: rawValue << 16 | (down ? 0xA : 0xB) << 8, data2: -1
            )?.cgEvent
            event?.setIntegerValueField(.eventSourceUserData, value: Hands.mark)
            event?.post(tap: .cghidEventTap)
        }
    }
}
