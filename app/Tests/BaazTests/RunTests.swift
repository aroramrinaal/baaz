// Tests for a request's life: moves replace, repeat or follow one another, and it ends once.

import XCTest
@testable import Baaz

final class RunTests: XCTestCase {
    private func move(_ number: Int, _ label: String) -> Move { Move(id: number, symbol: "x", label: label) }

    func testAMoveThatGrowsReplacesItself() {
        var run = Run("x")
        run.add(move(1, "Type “a”"))
        run.add(move(1, "Type “ab”"))
        XCTAssertEqual(run.moves.map(\.label), ["Type “ab”"])
        XCTAssertEqual(run.count, 1)
    }

    func testTheSameMoveAgainIsCounted() {
        var run = Run("x")
        for number in 1...3 { run.add(move(number, "Scroll down")) }
        run.add(move(3, "Scroll down"))
        run.add(move(4, "Click"))
        XCTAssertEqual(run.moves.map(\.count), [3, 1])
        XCTAssertEqual(run.count, 4)
    }

    func testItEndsOnce() {
        let start = Date(timeIntervalSince1970: 0)
        var run = Run("x", at: start)
        run.end(.stopped, at: start.addingTimeInterval(65))
        run.end(.done, "late")
        run.add(move(1, "Click"))
        XCTAssertEqual(run.outcome, .stopped)
        XCTAssertEqual(run.reply, "")
        XCTAssertTrue(run.moves.isEmpty)
        XCTAssertEqual(run.elapsed(at: .now), "1:05")
    }
}
