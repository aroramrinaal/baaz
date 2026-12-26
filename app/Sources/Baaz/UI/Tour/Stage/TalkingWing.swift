// The wing with a made-up voice: it opens and shuts the way it does when someone talks.

import SwiftUI

struct TalkingWing: View {
    enum State { case folded, ready, talking }
    let state: State
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: state != .talking || reduceMotion)) { timeline in
            let level = Self.level(at: timeline.date.timeIntervalSinceReferenceDate)
            Wing(pose: state == .talking ? .open(level) : state == .ready ? .ready : .folded)
                .animation(.follow, value: level)
                .animation(.foldWing, value: state)
        }
    }

    /// Syllables, louder and softer over a sentence: two waves that never quite line up.
    private static func level(at time: Double) -> Double {
        let syllable = abs(sin(time * 5.3)), sentence = 0.5 + 0.5 * sin(time * 1.9)
        return min(1, 0.22 + 0.5 * syllable + 0.28 * sentence * syllable)
    }
}
