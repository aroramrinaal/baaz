// Why the falcon moves. It faces ahead and blinks, once in a while it dips its beak, and after a
// while it dozes; dozing needs no clock at all. It never looks about or follows anything.

import Foundation

struct FalconMind {
    static let dozesAfter = 40.0
    /// From 0 to 1. Tests put their own here.
    var dice: () -> Double = { .random(in: 0...1) }

    private(set) var isDozing = false
    private var stirred = -Double.infinity
    private var blink = Double.infinity, blinkEnds = -Double.infinity
    private var peck = Double.infinity
    private var due: [(at: Double, kick: (inout FalconBody) -> Void)] = []

    /// Something happened: wake up, and start counting towards the next doze again.
    mutating func stir(at now: Double) {
        if isDozing || stirred == -.infinity {
            isDozing = false
            blink = now + 1.5 + 3 * dice()
            peck = now + Self.restsBeak(dice())
        }
        stirred = now
    }

    mutating func perform(_ gesture: Gesture, at now: Double) {
        stir(at: now)
        due += gesture.kicks.map { (now + $0.after, $0.kick) }
    }

    /// Set the body's targets for this moment.
    mutating func think(_ senses: Senses, at now: Double, moving body: inout FalconBody) {
        if senses.attending || senses.mood == .thinking || senses.mood == .troubled { stir(at: now) }
        isDozing = now - stirred > Self.dozesAfter

        for item in due where item.at <= now { item.kick(&body) }
        due.removeAll { $0.at <= now }

        if now >= blink, !isDozing {
            blinkEnds = now + 0.09
            blink = now + (senses.mood == .thinking ? 2 : 3.5) + 4 * dice()
        }

        if now >= peck, !isDozing {
            if senses.mood != .troubled { due += Gesture.peck.kicks.map { (now + $0.after, $0.kick) } }
            peck = now + Self.restsBeak(dice())
        }

        body.pitch.target = senses.mood == .troubled ? 9 : isDozing ? 10 : 0
        body.eye.target = senses.mood == .troubled || now < blinkEnds ? 0 : isDozing ? 0.4 : 1
        body.height.target = isDozing || senses.mood == .troubled ? 0.96 : 1
    }

    /// The beak is a distraction when it moves often: half a minute to a minute apart.
    private static func restsBeak(_ dice: Double) -> Double { 30 + 30 * dice }

    /// When there is next something to do, if nothing happens before then.
    func next(after now: Double) -> Double? {
        guard !isDozing else { return nil }
        let times = [blink, peck, blinkEnds, stirred + Self.dozesAfter + 0.01] + due.map(\.at)
        return times.filter { $0 > now && $0.isFinite }.min()
    }
}
