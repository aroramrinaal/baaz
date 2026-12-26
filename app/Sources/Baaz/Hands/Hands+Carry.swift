// The hands for the local steps: wait until an event has gone out, and aim at a place on the screen.
// A dropped event never reports back, so the wait also ends when the request is cancelled.

import AppKit

extension Hands {
    /// True once the event was sent; false when it is not one the hands know, or it was dropped.
    @MainActor func carry(_ step: Step) async -> Bool {
        guard !Task.isCancelled, Hands.problem(step) == nil else { return false }
        let once = Once<Bool>()
        run(step) { _ in once.give(true) }
        return await once.wait(atMost: 10, otherwise: false)
    }

    /// Nil for a place the hands cannot reach, such as a second screen: they would click somewhere else.
    func aim(_ name: String, at point: CGPoint, _ before: [String] = []) -> Step? {
        let area = area()
        guard area.width > 1, area.height > 1, area.contains(point) else { return nil }
        let x = (point.x - area.minX) / (area.width - 1) * units.0, y = (point.y - area.minY) / (area.height - 1) * units.1
        return .event(name, before + ["\(x)", "\(y)"], [])
    }
}
