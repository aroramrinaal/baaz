// Why Baaz holds still in the middle of a task, and for how long. Several reasons may hold at once, and
// it goes on when the last one is gone.

import Foundation

struct Brakes: Equatable {
    enum Reason: Hashable {
        /// The pointer, a click or a scroll: over once the hand has been still for a moment.
        case hand
        /// The user is writing somewhere. When that is over only they know, so they say it.
        case keys
        /// The talk key is down, or something is being written in the bar.
        case talking, writing
        /// "Ek minute."
        case asked
    }

    private(set) var reasons: Set<Reason> = []
    /// Whether anything on the Mac may be different since.
    private(set) var wasUsed = false

    var isOn: Bool { !reasons.isEmpty }
    /// It will not go on by itself.
    var waitsForUser: Bool { reasons.contains(.keys) || reasons.contains(.asked) }

    /// True when it was not held before.
    mutating func hold(_ reason: Reason) -> Bool {
        let wasFree = reasons.isEmpty
        if wasFree { wasUsed = false }
        reasons.insert(reason)
        if reason == .hand || reason == .keys { wasUsed = true }
        return wasFree
    }

    /// True when nothing holds it any more.
    mutating func release(_ reason: Reason) -> Bool { reasons.remove(reason) != nil && reasons.isEmpty }

    /// How long a hand has to be still, in seconds. After a click or a scroll the user is likely to look first.
    static func rest(after touch: UserWatch.Touch) -> Double { touch == .pointer ? 0.8 : 2 }
}
