// Presses, and what is picked up in one place and let go of in another.

import CoreGraphics

extension Gate {
    func press(_ step: Step, _ name: String, _ arguments: [String]) async -> Outcome {
        guard let point = senses.points(name, arguments).first else { return .skipped("\(name) has no place to go to") }
        // A click while something is being dragged would drop it.
        if pressed != nil { await letGo() }
        let place = await senses.at(point)
        let way = await clear(.press(name), at: place, point: point) { await senses.at(point) }
        if case .blocked(let outcome) = way { return outcome }
        let outcome = await carry(aimed(name, [point], step))
        guard case .done = outcome else { return outcome }
        written = ""
        if name == "mousedown" { pressed = (point, place) } else { landed(in: place) }
        return outcome
    }

    func release(_ step: Step, _ arguments: [String]) async -> Outcome {
        guard let from = pressed, let point = senses.points("mouseup", arguments).first else { return await carry(step) }
        // Down and up on one spot are one click, which was looked at when it went down.
        if hypot(point.x - from.point.x, point.y - from.point.y) <= 4 { pressed = nil; return await carry(step) }
        let place = await senses.at(point)
        switch await clear(.drop(from: from.place), at: place, point: point, look: { await senses.at(point) }) {
        case .blocked(let outcome): return outcome
        case .free:
            pressed = nil
            return await carry(step)
        case .asked:
            // It was let go of where it came from while the user was asked, so it is dragged anew.
            guard let again = senses.aim("drag", [from.point, point]) else { return .skipped("that is outside the screen") }
            guard await senses.at(from.point).isSameThing(as: from.place) else { return .skipped("what was to be dragged has changed; look at the screen again") }
            return await carry(again)
        }
    }

    func drag(_ step: Step, _ arguments: [String]) async -> Outcome {
        let points = senses.points("drag", arguments)
        guard points.count == 2 else { return .skipped("drag takes two places") }
        if pressed != nil { await letGo() }
        let from = await senses.at(points[0]), place = await senses.at(points[1])
        let way = await clear(.drop(from: from), at: place, point: points[1]) { await senses.at(points[1]) }
        if case .blocked(let outcome) = way { return outcome }
        if way.wasAsked, !(await senses.at(points[0]).isSame(as: from)) { return .skipped("what was to be dragged has changed; look at the screen again") }
        return await carry(step)
    }

    /// A click without a place goes to where the pointer was when it was checked, not where it is by now.
    private func aimed(_ name: String, _ points: [CGPoint], _ step: Step) -> Step {
        guard case .event(_, let arguments, let holding) = step, arguments.isEmpty, case .event(_, let there, _)? = senses.aim(name, points) else { return step }
        return .event(name, there, holding)
    }
}

extension Gate.Way {
    var wasAsked: Bool { if case .asked = self { true } else { false } }
}
