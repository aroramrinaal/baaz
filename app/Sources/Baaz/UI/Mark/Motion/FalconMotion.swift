// Runs the falcon: on each frame it takes in what there is to see, lets the mind decide and the
// body move, and puts out a pose. Once everything is at rest the clock stops, and it is set
// going again by the next glance or blink, by the pointer coming near, or by the bar.

import AppKit
import Observation

@MainActor @Observable final class FalconMotion {
    private(set) var pose = FalconPose()

    @ObservationIgnored var isStill = false { didSet { if isStill != oldValue { stir() } } }
    @ObservationIgnored private var cues = FalconCues()
    @ObservationIgnored private var body = FalconBody()
    @ObservationIgnored private var mind = FalconMind()
    @ObservationIgnored private let lookout = Lookout()
    @ObservationIgnored private weak var perch: PerchView?
    @ObservationIgnored private var last: Double?
    @ObservationIgnored private var lastPlace: CGPoint?
    @ObservationIgnored private var alarm: DispatchWorkItem?

    func landed(on perch: PerchView) {
        self.perch = perch
        lookout.place = { [weak perch] in perch?.place }
        lookout.onSight = { [weak self] in self?.stir() }
        lookout.start()
        mind.stir(at: CACurrentMediaTime())
        stir()
    }

    func left(_ perch: PerchView) {
        guard self.perch === perch else { return }
        alarm?.cancel()
        lookout.stop()
        self.perch = nil
    }

    /// Take the new cues, and react to what changed since the last ones.
    func take(_ new: FalconCues) {
        let now = CACurrentMediaTime()
        for gesture in new.gestures(since: cues) { mind.perform(gesture, at: now) }
        cues = new
        stir()
    }

    /// Start the clock, if it is not going already.
    func stir() {
        guard let perch, !perch.isTicking else { return }
        alarm?.cancel()
        last = nil
        perch.isTicking = true
    }

    func tick(at now: Double) {
        let time = min(1 / 20, max(0, now - (last ?? now - 1 / 60)))
        last = now
        feelThePerchMove()

        // Folded away or done greeting, it does not watch the pointer: only an open, curious
        // falcon or work in progress gives it something to look at.
        let working = cues.mood == .thinking
        let lively = cues.open && cues.curious
        let quarry = isStill || !(lively || working) ? nil : lookout.quarry(working: working, at: now)
        let senses = Senses(mood: cues.mood, quarry: quarry, attending: lively)
        mind.think(senses, at: now, moving: &body)
        if isStill { holdStill() } else { body.step(time) }
        if pose != body.pose { pose = body.pose }
        if isStill || body.isAtRest { rest(from: now) }
    }

    private func feelThePerchMove() {
        guard let perch, let place = perch.place else { return }
        if let was = lastPlace, was != place {
            let size = max(1, perch.bounds.width)
            body.carried(by: CGVector(dx: (place.x - was.x) / size, dy: (was.y - place.y) / size))
        }
        lastPlace = place
    }

    /// Only the eye still tells how Baaz is: open, or shut when something is wrong.
    private func holdStill() {
        body = FalconBody()
        body.eye.target = cues.mood == .troubled ? 0 : 1
        body.settle()
    }

    private func rest(from now: Double) {
        perch?.isTicking = false
        guard !isStill, let next = [mind.next(after: now), lookout.losesInterest.flatMap { $0 > now ? $0 : nil }].compactMap({ $0 }).min() else { return }
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.stir() } }
        alarm = work
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.01, next - now), execute: work)
    }
}
