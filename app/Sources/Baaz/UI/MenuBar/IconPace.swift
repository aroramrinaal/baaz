// When the icon changes, whatever the reason. It never flickers: a task that is over in a moment does not show at all,
// an app that is only passed through is not named, and how a task ended stays for a moment.

import Foundation

@MainActor final class IconPace {
    private(set) var shown = IconMood.resting
    var onChange: ((IconMood) -> Void)?

    /// The drill runs it faster.
    private let speed: Double
    private var next: IconMood?
    private var waiting: DispatchWorkItem?

    init(speed: Double = 1) { self.speed = speed }

    /// `end` is how a task ended, said once, when it does.
    func take(_ now: IconMood, end: IconMood? = nil) {
        if now == .resting {
            if let end, shown.canStop || shown == .asking { return show(end) }
            if shown.isEnd {
                // A task that began meanwhile is over already.
                if next != .resting { wait(0.6, for: .resting) }
                return
            }
        }
        guard now != shown else { return forget() }
        guard now != next else { return }
        let delay = Self.delay(from: shown, to: now)
        delay > 0 ? wait(delay, for: now) : show(now)
    }

    /// Seconds. Hearing, asking and stopping show at once.
    private static func delay(from old: IconMood, to new: IconMood) -> Double {
        switch (old, new) {
        case (.working, .working): 0.4
        case (.starting, .working): 0
        case (_, .paused): 0.25
        case (_, .working), (_, .starting): 0.3
        // Between letting go of the key and the task there is a blink of nothing.
        case (.finishing, .resting), (.listening, .resting): 0.15
        default: 0
        }
    }

    private func show(_ mood: IconMood) {
        forget()
        guard mood != shown else { return }
        shown = mood
        onChange?(mood)
        if mood.isEnd { wait(1.6, for: .resting) }
    }

    private func wait(_ seconds: Double, for mood: IconMood) {
        waiting?.cancel()
        next = mood
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.show(mood) } }
        waiting = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds / speed, execute: work)
    }

    private func forget() {
        waiting?.cancel()
        waiting = nil
        next = nil
    }
}
