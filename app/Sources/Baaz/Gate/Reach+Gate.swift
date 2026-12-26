// The gate's questions to accessibility, on Reach's own queue. A page that was asleep gets a moment to
// describe itself, so that the first click in a browser is not one Baaz knows nothing about.

import AppKit

extension Reach {
    func place(at point: CGPoint) async -> Place { await awake { PlaceReader.at(point) } }

    func focus() async -> Place { await awake { PlaceReader.focus() } }

    /// Asks the app in front for its page ahead of time.
    func wakeFront() {
        guard Permission.control.isGranted, let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != getpid() else { return }
        queue.async { _ = self.web.wake(app) }
    }

    private func awake(_ read: @escaping () -> Place) async -> Place {
        var place = await ask(read)
        guard Permission.control.isGranted, let app = NSRunningApplication(processIdentifier: place.pid), app.processIdentifier != getpid(), await ask({ self.web.wake(app) }) else { return place }
        for _ in 0..<6 where !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(150))
            place = await ask(read)
            if place.spot.sort == .control, place.spot.inPage || place.spot.isField { break }
        }
        return place
    }
}
