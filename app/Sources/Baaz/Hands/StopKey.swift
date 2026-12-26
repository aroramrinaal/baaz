// Esc pressed by the user (not by us) stops everything at once, whatever is in front.
// Events carry Hands.mark, so the stop key only reacts to the user's own presses.

import AppKit

final class StopKey {
    private var tap: CFMachPort?; private let hit: () -> Void
    init(_ hit: @escaping () -> Void) {
        self.hit = hit
        tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly, eventsOfInterest: 1 << CGEventType.keyDown.rawValue, callback: { _, _, e, me in
            if e.getIntegerValueField(.keyboardEventKeycode) == 53, e.getIntegerValueField(.eventSourceUserData) != Hands.mark { let m = Unmanaged<StopKey>.fromOpaque(me!).takeUnretainedValue(); DispatchQueue.main.async { m.hit() } }
            return Unmanaged.passUnretained(e) }, userInfo: Unmanaged.passUnretained(self).toOpaque())
        if let tap { CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes); CGEvent.tapEnable(tap: tap, enable: true) }
    }
    var works: Bool { tap != nil }
}
