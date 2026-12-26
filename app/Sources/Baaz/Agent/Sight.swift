// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// Capturing the screen, and recovering when it goes blind: the eyes, capture flag and retry turn.
// Model owns the session epoch and trouble; Sight calls back so open and seeAgain stay in order.

import AppKit

@MainActor final class Sight {
    let eyes = Eyes()
    var onBlind: (() -> Void)?
    private var capturing = false
    private var seeTurn = 0

    func start() {
        eyes.onBlind = { [weak self] in Task { @MainActor in self?.onBlind?() } }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.onBlind?() }
        }
    }

    /// Open capture once; Model checks its epoch after the await, before the overlay covers.
    func open(isCurrent: () -> Bool, onSuccess: () -> Void, onFailure: () -> Void) async {
        guard !capturing, isCurrent() else { return }
        capturing = true
        do { try await eyes.start() } catch {
            guard isCurrent() else { return }
            shut()
            onFailure()
            return
        }
        guard capturing, isCurrent() else { return }
        onSuccess()
        Overlay.shared.cover(eyes.area)
    }

    /// Drop the hands before stopping the eyes, then retry after 400 ms and once a second on failure.
    func seeAgain(dropHands: () -> Void, onSuccess: @escaping @MainActor () -> Void, onFailure: @escaping @MainActor () -> Void) {
        guard capturing else { return }
        seeTurn += 1
        let mine = seeTurn
        dropHands()
        eyes.stop()
        Task { @MainActor [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: .milliseconds(400))
            while self.capturing, mine == self.seeTurn {
                do {
                    try await self.eyes.start()
                    guard self.capturing, mine == self.seeTurn else { return }
                    Overlay.shared.cover(self.eyes.area)
                    onSuccess()
                    return
                } catch {
                    guard self.capturing, mine == self.seeTurn else { return }
                    self.eyes.stop()
                    onFailure()
                    try? await Task.sleep(for: .seconds(1))
                }
            }
        }
    }

    /// Reset the overlay before stopping the eyes; a no-op when capture is already off.
    func shut() {
        guard capturing else { return }
        capturing = false
        seeTurn += 1
        Overlay.shared.reset()
        eyes.stop()
    }
}
