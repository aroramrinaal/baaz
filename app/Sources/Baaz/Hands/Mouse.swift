// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// Where the pointer is, whether a button is held, and every mouse event the hands send.
// Drags, and moves with the button held, go in ten small steps so apps see them as drags.

import AppKit

final class Mouse {
    private let poster: EventPoster
    var at: CGPoint
    private(set) var mouseHeld = false
    private var pressedAt = CGPoint.zero

    init(_ poster: EventPoster, at: CGPoint) { self.poster = poster; self.at = at }

    private func event(_ t: CGEventType, _ b: CGMouseButton = .left, _ n: Int64 = 1, _ f: CGEventFlags = []) { let e = CGEvent(mouseEventSource: poster.src, mouseType: t, mouseCursorPosition: at, mouseButton: b); e?.setIntegerValueField(.mouseEventClickState, value: n); e?.flags = f; poster.post(e) }
    func click(_ p: CGPoint?, _ b: CGMouseButton, _ n: Int, _ f: CGEventFlags) {
        let (d, u): (CGEventType, CGEventType) = b == .left ? (.leftMouseDown, .leftMouseUp) : b == .right ? (.rightMouseDown, .rightMouseUp) : (.otherMouseDown, .otherMouseUp)
        if let p { at = p; event(.mouseMoved, .left, 0, f); poster.gap(1) }
        for k in 1...n { event(d, b, Int64(k), f); poster.gap(4); event(u, b, Int64(k), f); if k < n { poster.gap(20) } }
    }
    private func glide(_ p: CGPoint, _ f: CGEventFlags) { let s = at; for k in 1...10 { at = CGPoint(x: s.x + (p.x - s.x) * Double(k) / 10, y: s.y + (p.y - s.y) * Double(k) / 10); event(.leftMouseDragged, .left, 1, f); poster.gap(4) } }
    func move(_ p: CGPoint?, _ f: CGEventFlags) { guard let p else { return }; if mouseHeld { glide(p, f) } else { at = p; event(.mouseMoved, .left, 0, f) } }
    func down(_ p: CGPoint?, _ f: CGEventFlags) { if let p { at = p; event(.mouseMoved, .left, 0, f); poster.gap(1) }; event(.leftMouseDown, .left, 1, f); mouseHeld = true; pressedAt = at }
    func up(_ p: CGPoint?, _ f: CGEventFlags) { if let p { glide(p, f) }; event(.leftMouseUp, .left, 1, f); mouseHeld = false }
    func drag(_ p: CGPoint?, _ to: CGPoint?, _ f: CGEventFlags) {
        guard let p, let to else { return }
        at = p; event(.mouseMoved, .left, 0, f); poster.gap(2); event(.leftMouseDown, .left, 1, f); poster.gap(10)
        for k in 1...10 { at = CGPoint(x: p.x + (to.x - p.x) * Double(k) / 10, y: p.y + (to.y - p.y) * Double(k) / 10); event(.leftMouseDragged, .left, 1, f); poster.gap(4) }
        poster.gap(10); event(.leftMouseUp, .left, 1, f)
    }
    func scroll(_ n: Double?, _ p: CGPoint?, _ f: CGEventFlags) {
        guard let n else { return }
        if let p { at = p; event(.mouseMoved, .left, 0, f); poster.gap(1) }
        let e = CGEvent(scrollWheelEvent2Source: poster.src, units: .line, wheelCount: 1, wheel1: Int32(min(max(n * 3, -300), 300)), wheel2: 0, wheel3: 0); e?.location = at; e?.flags = f; poster.post(e)
    }
    /// Back where it was pressed, since letting go anywhere else would drop what is held there.
    func release(_ f: CGEventFlags) { if mouseHeld { if at != pressedAt { glide(pressedAt, f) }; event(.leftMouseUp, .left, 1, f); mouseHeld = false } }
}
