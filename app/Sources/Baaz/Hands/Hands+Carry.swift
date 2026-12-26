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
    func aim(_ name: String, at point: CGPoint, _ before: [String] = []) -> Step? { aim(name, through: [point], before) }

    func aim(_ name: String, through points: [CGPoint], _ before: [String] = []) -> Step? {
        let area = area()
        guard area.width > 1, area.height > 1, points.allSatisfy(area.contains) else { return nil }
        var written = before
        for point in points {
            let x = (point.x - area.minX) / (area.width - 1) * units.0, y = (point.y - area.minY) / (area.height - 1) * units.1
            written += ["\(x)", "\(y)"]
        }
        return .event(name, written, [])
    }

    /// For the live loop: nil when the step was dropped.
    func carry(_ step: Step, ticket: Int) async -> Double? {
        let once = Once<Double?>()
        run(step, ticket: ticket) { once.give($0) }
        return await once.wait(atMost: 10, otherwise: nil)
    }

    func loosen(ticket: Int) async {
        guard ticket == self.ticket else { return }  // everything was let go of when it was dropped
        let once = Once<Bool>()
        loosen { once.give(true) }
        _ = await once.wait(atMost: 2, otherwise: false)
    }
}
