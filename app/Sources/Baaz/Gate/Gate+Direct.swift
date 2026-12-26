// A control that another app's window lies over: a click would go to that window, so the control is
// pressed through accessibility. It is judged like a click, only by itself and not by what is on top.

import CoreGraphics

extension Gate {
    struct Direct: Sendable {
        let place: @Sendable () async -> Place
        var deed = "click"
        /// False when it cannot be pressed that way.
        let press: @Sendable () async -> Bool
    }

    func pass(_ direct: Direct, at point: CGPoint, act: Int, ticket: Int) async -> Outcome {
        begin(ticket)
        senses.hold(act)
        let outcome = await press(direct, at: point)
        if Task.isCancelled { return .dropped }
        if case .refused = outcome { return outcome }
        senses.resume(act, hasAsked)
        return outcome
    }

    private func press(_ direct: Direct, at point: CGPoint) async -> Outcome {
        if pressed != nil { await letGo() }
        let place = await direct.place()
        if case .blocked(let outcome) = await clear(.press(direct.deed), at: place, point: point, look: direct.place) { return outcome }
        guard !Task.isCancelled else { return .dropped }
        guard await direct.press() else { return .skipped("another window lies over it; move that away or use the keyboard") }
        written = ""
        typing = nil
        landed(in: place)
        return .done(Clock.ms())
    }
}
