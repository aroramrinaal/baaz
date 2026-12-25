// What the falcon could be looking at: the spot where Baaz just acted while it works,
// and otherwise your pointer, as long as it is near and moving.

import AppKit

@MainActor final class Lookout {
    /// Called when the pointer moves within sight of `place`.
    var onSight: () -> Void = {}
    var place: () -> CGPoint? = { nil }

    private static let sight = 340.0, interest = 1.6
    private var ears: [Any] = []
    private var seen: (at: CGPoint, when: Double)?

    func start() {
        guard ears.isEmpty else { return }
        let kinds: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
        // Watching where the pointer goes needs no permission, unlike watching keys.
        if let far = NSEvent.addGlobalMonitorForEvents(matching: kinds, handler: { [weak self] _ in MainActor.assumeIsolated { self?.look() } }) { ears.append(far) }
        if let near = NSEvent.addLocalMonitorForEvents(matching: kinds, handler: { [weak self] event in MainActor.assumeIsolated { self?.look() }; return event }) { ears.append(near) }
    }

    func stop() {
        ears.forEach(NSEvent.removeMonitor)
        ears = []
    }

    private func look() {
        guard let place = place() else { return }
        let mouse = NSEvent.mouseLocation
        guard hypot(mouse.x - place.x, mouse.y - place.y) < Self.sight else { return }
        seen = (mouse, CACurrentMediaTime())
        onSight()
    }

    /// From the falcon to its quarry, with y down.
    func quarry(working: Bool, at now: Double) -> CGVector? {
        guard let place = place() else { return nil }
        if working {
            guard let act = Overlay.shared.lastAct, now - act.when < 2.2, let top = NSScreen.screens.first?.frame.maxY else { return nil }
            return CGVector(dx: act.at.x - place.x, dy: place.y - (top - act.at.y))
        }
        guard let seen, now - seen.when < Self.interest else { return nil }
        return CGVector(dx: seen.at.x - place.x, dy: place.y - seen.at.y)
    }

    /// When the pointer stops being interesting.
    var losesInterest: Double? { seen.map { $0.when + Self.interest + 0.01 } }
}
