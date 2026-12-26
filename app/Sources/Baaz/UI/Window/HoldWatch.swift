// Notices that a held key is up although macOS never said so, which happens when another app or the lock
// screen takes the keyboard in between. It reads the keyboard's state and needs no permission.

import AppKit
import Carbon.HIToolbox

@MainActor final class HoldWatch {
    private var timer: Timer?
    private var misses = 0, seen = false

    func start(_ lost: @escaping @MainActor () -> Void) {
        stop()
        misses = 0
        seen = false  // a Mac that does not tell about its keys must not cut every hold short
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let isDown = Self.isDown
                self.seen = self.seen || isDown
                self.misses = isDown || !self.seen ? 0 : self.misses + 1
                // Three times in a row, since the agent's own keys may show up here for a moment.
                if self.misses >= 3 { self.stop(); lost() }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private static var isDown: Bool {
        CGEventSource.flagsState(.hidSystemState).contains(.maskAlternate) || CGEventSource.keyState(.hidSystemState, key: CGKeyCode(kVK_Space))
    }
}
