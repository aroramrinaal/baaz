// Tests for the window's place: it grows upwards from its foot and stays on the screen.

import XCTest
@testable import Baaz

final class PlacementTests: XCTestCase {
    private let screen = CGRect(x: 0, y: 80, width: 1500, height: 900)

    func testItGrowsUpwardsFromItsFoot() {
        let place = Placement(foot: Placement.home(in: screen), margin: 30)
        let small = place.frame(for: CGSize(width: 120, height: 120), in: screen)
        let large = place.frame(for: CGSize(width: 600, height: 400), in: screen)
        XCTAssertEqual(small.minY, large.minY)
        XCTAssertEqual(small.midX, large.midX)
        XCTAssertEqual(small.minY + 30, 96)
    }

    func testATallCardStaysOnTheScreen() {
        let place = Placement(foot: CGPoint(x: 1490, y: 900), margin: 30)
        let frame = place.frame(for: CGSize(width: 600, height: 400), in: screen)
        XCTAssertEqual(frame.maxY, screen.maxY + 30)
        XCTAssertEqual(frame.maxX, screen.maxX + 30)
    }

    func testDraggingMovesTheFoot() {
        var place = Placement(margin: 30)
        place.moved(to: CGRect(x: 100, y: 200, width: 120, height: 120))
        XCTAssertEqual(place.foot, CGPoint(x: 160, y: 230))
    }
}
