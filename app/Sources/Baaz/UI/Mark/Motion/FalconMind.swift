// Why the falcon moves. It faces ahead and blinks, once in a while it dips its beak, and after a
// while it dozes; dozing needs no clock at all. Only when it is curious does it look about. Birds do not pan: the eye goes first,
// and the head follows in one quick snap once the thing is far enough off.

import Foundation

struct FalconMind {
    static let dozesAfter = 40.0
    /// From 0 to 1. Tests put their own here.
    var dice: () -> Double = { .random(in: 0...1) }

    private(set) var isDozing = false
    private var aim = Aim.ahead
    private var stirred = -Double.infinity
    private var glance = Double.infinity, glanceEnds = Double.infinity
    private var blink = Double.infinity, blinkEnds = -Double.infinity
    private var peck = Double.infinity
    private var due: [(at: Double, kick: (inout FalconBody) -> Void)] = []

    /// Something happened: wake up, and start counting towards the next doze again.
    mutating func stir(at now: Double) {
        if isDozing || stirred == -.infinity {
            isDozing = false
            glance = now + 2 + 3 * dice()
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
        if senses.quarry != nil || senses.attending || senses.mood == .thinking || senses.mood == .troubled { stir(at: now) }
        isDozing = now - stirred > Self.dozesAfter

        for item in due where item.at <= now { item.kick(&body) }
        due.removeAll { $0.at <= now }

        look(senses, at: now)
        if now >= blink, !isDozing {
            blinkEnds = now + 0.09
            blink = now + (senses.mood == .thinking ? 2 : 3.5) + 4 * dice()
        }

        if now >= peck, !isDozing {
            if senses.mood != .troubled { due += Gesture.peck.kicks.map { (now + $0.after, $0.kick) } }
            peck = now + Self.restsBeak(dice())
        }

        body.facing.target = aim.facing
        body.pitch.target = senses.mood == .troubled ? 9 : isDozing ? 10 : aim.pitch
        body.gazeX.target = aim.gaze.x
        body.gazeY.target = aim.gaze.y
        body.eye.target = senses.mood == .troubled || now < blinkEnds ? 0 : isDozing ? 0.4 : 1
        body.height.target = isDozing || senses.mood == .troubled ? 0.96 : 1
    }

    /// The beak is a distraction when it moves often: half a minute to a minute apart.
    private static func restsBeak(_ dice: Double) -> Double { 30 + 30 * dice }

    /// When there is next something to do, if nothing happens before then.
    func next(after now: Double) -> Double? {
        guard !isDozing else { return nil }
        let times = [blink, peck, blinkEnds, glance, glanceEnds, stirred + Self.dozesAfter + 0.01] + due.map(\.at)
        return times.filter { $0 > now && $0.isFinite }.min()
    }

    private mutating func look(_ senses: Senses, at now: Double) {
        guard senses.curious else { aim = .ahead; return }
        if let quarry = senses.quarry {
            follow(Aim(at: quarry, from: aim.facing), at: now)
            glance = now + 2 + 2 * dice()
            glanceEnds = now
        } else if now >= glance {
            wander(at: now)
        } else if now >= glanceEnds {
            glanceEnds = .infinity
            follow(.ahead, at: now)
        }
    }

    /// The eye goes at once. The head waits until it is worth moving.
    private mutating func follow(_ new: Aim, at now: Double) {
        aim.gaze = new.gaze
        if new.facing != aim.facing { blinkEnds = now + 0.07 }  // birds blink as they turn
        if new.facing != aim.facing || abs(new.pitch - aim.pitch) > 4 || new == .ahead {
            aim.facing = new.facing
            aim.pitch = new.pitch
        }
    }

    /// A short glance at nothing much, never over its shoulder.
    private mutating func wander(at now: Double) {
        follow(Aim(pitch: (dice() * 2 - 1) * 6, gaze: CGPoint(x: dice() * 1.6 - 0.6, y: dice() * 1.4 - 0.7)), at: now)
        glanceEnds = now + 0.9 + dice()
        glance = glanceEnds + 4 + 5 * dice()
    }
}
