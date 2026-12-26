// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// Notices the user's own hands while Baaz is at work: Esc, a click, a scroll, a key, or the pointer moving
// on purpose. Baaz's events carry Hands.mark and are passed over. It only listens, on a thread of its own,
// and only while there is something to stop. Which key it was is not looked at, apart from Baaz's own two.

import AppKit

final class UserWatch: @unchecked Sendable {
    enum Touch { case esc, pointer, click, scroll, key }

    /// Points the pointer has to travel within half a second: a bumped trackpad is no wish to take over.
    static let travel = 30.0

    private let touched: @Sendable (Touch, CGPoint) -> Void
    private let lock = NSLock()
    private var tap: CFMachPort?
    private var way = 0.0, wayBegan = 0.0
    private var on = false

    init(_ touched: @escaping @Sendable (Touch, CGPoint) -> Void) { self.touched = touched }

    var isOn: Bool {
        get { lock.lock(); defer { lock.unlock() }; return on }
        set {
            if newValue, tap == nil { open() }
            lock.lock(); defer { lock.unlock() }
            guard on != newValue else { return }
            on = newValue
            way = 0
            if let tap { CGEvent.tapEnable(tap: tap, enable: newValue) }
        }
    }

    /// Works once Accessibility is allowed; until then it is tried again each time it is turned on.
    private func open() {
        let kinds: [CGEventType] = [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel, .keyDown]
        let mask = kinds.reduce(CGEventMask(0)) { $0 | 1 << $1.rawValue }
        guard let made = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly, eventsOfInterest: mask, callback: { _, kind, event, me in
            if let me { Unmanaged<UserWatch>.fromOpaque(me).takeUnretainedValue().saw(kind, event) }
            return Unmanaged.passUnretained(event)
        }, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return }
        CGEvent.tapEnable(tap: made, enable: false)
        tap = made
        let thread = Thread {
            CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, made, 0), .commonModes)
            CFRunLoopRun()
        }
        thread.name = "user watch"
        thread.qualityOfService = .userInteractive
        thread.start()
    }

    private func saw(_ kind: CGEventType, _ event: CGEvent) {
        if kind == .tapDisabledByTimeout || kind == .tapDisabledByUserInput {
            lock.lock(); defer { lock.unlock() }
            if on, let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return
        }
        guard event.getIntegerValueField(.eventSourceUserData) != Hands.mark, let touch = read(kind, event) else { return }
        touched(touch, event.location)
    }

    private func read(_ kind: CGEventType, _ event: CGEvent) -> Touch? {
        switch kind {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown: return .click
        // A scroll runs on by itself after the fingers have left.
        case .scrollWheel: return event.getIntegerValueField(.scrollWheelEventMomentumPhase) == 0 ? .scroll : nil
        case .keyDown: return Self.key(event)
        default: return hasTravelled(event) ? .pointer : nil
        }
    }

    /// By what the hand did and not by where the pointer is, since Baaz moves that too.
    private func hasTravelled(_ event: CGEvent) -> Bool {
        let step = hypot(event.getDoubleValueField(.mouseEventDeltaX), event.getDoubleValueField(.mouseEventDeltaY)), now = Clock.ms()
        lock.lock(); defer { lock.unlock() }
        if now - wayBegan > 500 { (way, wayBegan) = (0, now) }
        way += step
        guard way >= Self.travel else { return false }
        (way, wayBegan) = (0, now)
        return true
    }

    /// ⌥Space talks, and is heard elsewhere.
    private static func key(_ event: CGEvent) -> Touch? {
        let code = event.getIntegerValueField(.keyboardEventKeycode), held = event.flags.intersection([.maskCommand, .maskControl, .maskAlternate, .maskShift])
        if code == 53 { return .esc }
        return code == 49 && held == .maskAlternate ? nil : .key
    }
}
