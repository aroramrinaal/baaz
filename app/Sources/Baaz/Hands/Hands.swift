// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// Carries out RIL steps, in order, on its own queue.
// A step with a problem is not carried out; events carry Hands.mark so that UserWatch passes over them.

import AppKit

final class Hands {
    let area: () -> CGRect
    var units = (999.0, 999.0)
    let dry: Bool
    static let mark: Int64 = 0x4C495645
    private let q: DispatchQueue
    private let poster: EventPoster
    private let mouse: Mouse
    private let keyboard: Keyboard
    private var epoch = 0
    private let lock = NSLock()
    var show: ((String, [CGPoint], String) -> Void)?
    /// Says whether something of Baaz's own had to step aside, which takes the screen a moment to know.
    var beforePointing: (([CGPoint]) -> Bool)?
    var keepPointer = false, lead = 0.0
    var pointer: CGPoint { mouse.at }
    private var userAt: CGPoint?, steps = 0
    private static let pointing: Set<String> = ["click", "right", "middle", "double", "triple", "move", "mousedown", "drag", "scroll"], restoring: Set<String> = ["click", "right", "middle", "double", "triple", "drag", "scroll"]

    init(area: @escaping () -> CGRect, pid: pid_t? = nil, dry: Bool = false) {
        self.area = area
        self.dry = dry
        let q = DispatchQueue(label: "hands", qos: .userInteractive), poster = EventPoster(pid: pid)
        self.q = q
        self.poster = poster
        self.mouse = Mouse(poster, at: CGEvent(source: nil)?.location ?? .zero)
        self.keyboard = Keyboard(poster, queue: q)
    }

    func drop() { lock.lock(); epoch += 1; lock.unlock(); q.async { self.letGo() } }
    /// Drawn when a step arrives. Dropping makes every ticket drawn before it worthless.
    var ticket: Int { lock.lock(); defer { lock.unlock() }; return epoch }
    func run(_ s: Step, done: @escaping (Double) -> Void) { run(s, ticket: ticket) { if let time = $0 { done(time) } } }
    /// `done` gets nil when the step was dropped.
    func run(_ s: Step, ticket: Int, done: @escaping (Double?) -> Void) {
        q.async { guard ticket == self.ticket else { return done(nil) }; if self.dry { self.preview(s) } else { self.perform(s) }; done(Clock.ms()) }
    }
    /// Lets go of everything that is held, but leaves what waits.
    func loosen(done: @escaping () -> Void) { q.async { self.letGo(); done() } }
    private func point(_ a: [String], _ i: Int) -> CGPoint? {
        guard a.count >= i + 2, let x = Double(a[i]), let y = Double(a[i + 1]) else { return nil }; let r = area()
        return CGPoint(x: r.minX + min(max(x, 0), units.0) / units.0 * (r.width - 1), y: r.minY + min(max(y, 0), units.1) / units.1 * (r.height - 1))
    }
    func perform(_ s: Step) {
        steps += 1
        guard case .event(let name, let a, let held) = s else { if case .text(let t) = s { tell("type", [], t); keyboard.type(t) }; return }
        let p = places(name, a); tell(name, p, label(name, a, held))
        if Hands.pointing.contains(name), beforePointing?(p) == true { poster.gap(45) }
        if lead > 0, !p.isEmpty, Hands.pointing.contains(name) { poster.gap(lead) }
        let user = keepPointer && Hands.restoring.contains(name) ? userPointer() : nil
        let f = keyboard.flags(held).union(keyboard.heldFlags)
        if !held.isEmpty, name != "key" { keyboard.hold(f) { act(name, a, f) } } else { act(name, a, f) }
        if let user { giveBack(user) }
    }
    private func preview(_ s: Step) {
        guard case .event(let name, let a, let held) = s else { if case .text(let t) = s { tell("type", [], t) }; return }
        let p = places(name, a); tell(name, p, label(name, a, held)); if Hands.pointing.contains(name), let l = p.last { mouse.at = l }
    }
    private func label(_ n: String, _ a: [String], _ held: [String]) -> String { n == "note" ? (a.count > 2 ? a[2] : "") : n == "key" || n == "keydown" ? (held + a).joined(separator: "+") : a.first ?? "" }
    private func tell(_ n: String, _ p: [CGPoint], _ t: String) { if let show { DispatchQueue.main.async { show(n, p, t) } } }
    func places(_ n: String, _ a: [String]) -> [CGPoint] {
        switch n {
        case "click", "right", "middle", "double", "triple", "move", "mousedown", "mouseup", "point", "note": return [point(a, 0) ?? mouse.at]
        case "drag", "mark", "arrow": return [point(a, 0), point(a, 2)].compactMap { $0 }
        case "scroll": return [a.count == 3 ? point(a, 1) ?? mouse.at : mouse.at]
        default: return []
        }
    }
    private func userPointer() -> CGPoint? {
        guard !mouse.mouseHeld, let now = CGEvent(source: nil)?.location else { return nil }
        if userAt == nil || hypot(now.x - mouse.at.x, now.y - mouse.at.y) > 2 { userAt = now }
        return userAt
    }
    private func giveBack(_ u: CGPoint) {
        let k = steps
        q.asyncAfter(deadline: .now() + .milliseconds(60)) { [self] in
            guard k == steps, !mouse.mouseHeld, let now = CGEvent(source: nil)?.location, hypot(now.x - mouse.at.x, now.y - mouse.at.y) <= 2 else { return }
            CGWarpMouseCursorPosition(u); CGAssociateMouseAndMouseCursorPosition(1)
        }
    }
    private func letGo() { keyboard.keyUp([]); mouse.release(keyboard.heldFlags) }
    private func act(_ name: String, _ a: [String], _ f: CGEventFlags) {
        switch name {
        case "click": mouse.click(point(a, 0), .left, 1, f)
        case "right": mouse.click(point(a, 0), .right, 1, f)
        case "middle": mouse.click(point(a, 0), .center, 1, f)
        case "double": mouse.click(point(a, 0), .left, 2, f)
        case "triple": mouse.click(point(a, 0), .left, 3, f)
        case "move": mouse.move(point(a, 0), f)
        case "mousedown": mouse.down(point(a, 0), f)
        case "mouseup": mouse.up(point(a, 0), f)
        case "keydown": keyboard.keyDown(a)
        case "keyup": keyboard.keyUp(a)
        case "done", "fail": letGo()
        case "drag": mouse.drag(point(a, 0), point(a, 2), f)
        case "scroll": mouse.scroll(a.first.flatMap(Double.init), point(a, 1), f)
        case "key": keyboard.press(a)
        default: break
        }
    }
}
