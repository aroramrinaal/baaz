// Tests for how the falcon moves, run on a made-up clock: what it looks at, when it blinks and
// dozes, how it takes being carried, and that it always comes to rest.

import XCTest
@testable import Baaz

final class FalconMotionTests: XCTestCase {
    private var mind = FalconMind()
    private var body = FalconBody()
    private var now = 0.0

    override func setUp() {
        mind = FalconMind()
        mind.dice = { 0.5 }
        body = FalconBody()
        now = 0
        mind.stir(at: 0)
    }

    @discardableResult private func run(_ seconds: Double, _ senses: Senses = Senses()) -> [FalconPose] {
        (0..<Int(seconds * 60)).map { _ in
            now += 1 / 60
            mind.think(senses, at: now, moving: &body)
            body.step(1 / 60)
            return body.pose
        }
    }

    func testItLooksAtWhatCaughtItsEye() {
        XCTAssertGreaterThan(run(1, Senses(quarry: CGVector(dx: 200, dy: 150))).last!.pitch, 5)
        let up = run(1, Senses(quarry: CGVector(dx: -200, dy: -150))).last!
        XCTAssertEqual(up.facing, -1, accuracy: 0.02)
        XCTAssertLessThan(up.pitch, -5)
    }

    func testItDoesNotFlickerWhenThePointerIsStraightAbove() {
        run(1, Senses(quarry: CGVector(dx: -100, dy: -100)))
        let poses = run(0.5, Senses(quarry: CGVector(dx: 5, dy: -100)))
        XCTAssertTrue(poses.allSatisfy { $0.facing < 0 })
    }

    func testItBlinksButIsMostlyAwake() {
        let eyes = run(20).map(\.eye)
        XCTAssertLessThan(eyes.min()!, 0.2)
        XCTAssertGreaterThan(eyes.filter { $0 > 0.9 }.count, eyes.count * 8 / 10)
    }

    func testItDozesWhenLeftAloneAndThenNeedsNoClock() {
        run(FalconMind.dozesAfter + 3)
        XCTAssertTrue(mind.isDozing)
        XCTAssertTrue(body.isAtRest)
        XCTAssertNil(mind.next(after: now))
        XCTAssertEqual(body.pose.eye, 0.4, accuracy: 0.02)
        run(0.5, Senses(quarry: CGVector(dx: 50, dy: 0)))
        XCTAssertFalse(mind.isDozing)
        XCTAssertGreaterThan(body.pose.eye, 0.9)
    }

    func testItNeverDozesInAConversation() {
        run(FalconMind.dozesAfter + 3, Senses(attending: true))
        XCTAssertFalse(mind.isDozing)
    }

    func testTheEyeIsShutWhileThereIsTrouble() {
        XCTAssertTrue(run(8, Senses(mood: .troubled)).dropFirst(30).allSatisfy { $0.eye < 0.05 })
    }

    func testTheHeadStaysBehindWhenItsPerchMovesAndThenCatchesUp() {
        body.carried(by: CGVector(dx: 1, dy: 0))
        XCTAssertLessThan(body.pose.shift.x, -0.05)
        XCTAssertLessThan(body.pose.roll, -5)
        run(2)
        XCTAssertEqual(body.pose.shift.x, 0, accuracy: 0.002)
    }

    func testTheHeadNeverLeavesItsPlace() {
        body.carried(by: CGVector(dx: 50, dy: -50))
        XCTAssertLessThanOrEqual(abs(body.pose.shift.x), 0.13)
        XCTAssertLessThanOrEqual(abs(body.pose.shift.y), 0.1)
    }

    func testEveryGestureShowsAndThenSettles() {
        for gesture in [Gesture.perk, .tuck, .nod, .shake, .peck, .strike] {
            setUp()
            let still = body.pose
            mind.perform(gesture, at: now)
            let poses = run(1.4)
            XCTAssertTrue(poses.contains { abs($0.pitch - still.pitch) > 0.4 || abs($0.facing - still.facing) > 0.2 || abs($0.height - still.height) > 0.02 }, "\(gesture)")
            XCTAssertEqual(poses.last!.facing, 1, accuracy: 0.03, "\(gesture)")
        }
    }

    func testCuesCallForTheRightGestures() {
        let old = FalconCues(open: true, steps: 2)
        XCTAssertEqual(FalconCues(open: true, outcome: .done, steps: 2).gestures(since: old), [.nod])
        XCTAssertEqual(FalconCues(open: true, outcome: .failed, steps: 2).gestures(since: old), [.shake])
        XCTAssertEqual(FalconCues(open: false, steps: 0).gestures(since: old), [.tuck])
        XCTAssertEqual(FalconCues(open: true, steps: 3).gestures(since: old), [.strike])
    }
}
