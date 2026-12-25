// Tests for the falcon: it is drawn inside its square, and its eye blinks and looks about in range.

import XCTest
@testable import Baaz

@MainActor final class OrbTests: XCTestCase {
    func testTheFalconStaysInsideItsSquare() {
        let square = CGRect(x: 10, y: 20, width: 38, height: 38)
        for part in [FalconPart.plumage, .hood, .beak, .iris, .pupil] {
            XCTAssertTrue(square.contains(part.path(in: square).boundingRect), "\(part)")
        }
    }

    func testTheEyeShutsAndOpensAndIsMostlyOpen() {
        let lids = stride(from: 0, to: 3.4, by: 0.01).map { Orb.lid(at: $0) }
        XCTAssertEqual(lids.min()!, 0, accuracy: 0.01)
        XCTAssertTrue(lids.allSatisfy { (0...1).contains($0) })
        XCTAssertGreaterThan(lids.filter { $0 == 1 }.count, 300)
    }

    func testItLooksBothWays() {
        let looks = stride(from: 0, to: 5, by: 0.05).map { Orb.look(at: $0) }
        XCTAssertEqual(looks.min(), -1)
        XCTAssertEqual(looks.max(), 1)
    }
}
