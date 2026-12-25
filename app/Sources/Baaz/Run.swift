// One request, from the moment it is asked until its card goes away.
// Moves are what the agent did, in order; the same move twice in a row is counted, not repeated.

import Foundation

struct Move: Identifiable, Equatable {
    var id: Int
    let symbol: String
    var label: String
    var place = ""
    var count = 1

    func sameKind(as other: Move) -> Bool { label == other.label && place == other.place }
}

struct Run: Equatable {
    enum Outcome { case done, failed, stopped }

    let request: String
    let began: Date
    private(set) var ended: Date?
    private(set) var moves: [Move] = []
    private(set) var outcome: Outcome?
    private(set) var reply = ""

    init(_ request: String, at date: Date = .now) {
        self.request = request
        began = date
    }

    var isLive: Bool { outcome == nil }
    var count: Int { moves.reduce(0) { $0 + $1.count } }

    /// A move's text arrives in pieces, so one with a number we know replaces the earlier version.
    mutating func add(_ move: Move) {
        guard isLive else { return }
        if let last = moves.last, last.id == move.id {
            var newer = move
            newer.count = last.count
            moves[moves.count - 1] = newer
        } else if let last = moves.last, last.sameKind(as: move) {
            moves[moves.count - 1].id = move.id
            moves[moves.count - 1].count += 1
        } else {
            moves.append(move)
        }
    }

    mutating func end(_ outcome: Outcome, _ reply: String = "", at date: Date = .now) {
        guard isLive else { return }
        self.outcome = outcome
        self.reply = reply
        ended = date
    }

    func elapsed(at now: Date) -> String {
        let seconds = max(0, Int((ended ?? now).timeIntervalSince(began)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
