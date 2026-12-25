// Tests for the falcon's drawing: every part lies inside its square.

import XCTest
@testable import Baaz

final class FalconTests: XCTestCase {
    func testTheFalconStaysInsideItsSquare() {
        let square = CGRect(x: 10, y: 20, width: 38, height: 38)
        for part in [FalconPart.plumage, .hood, .beak, .iris, .pupil, .glint] {
            XCTAssertTrue(square.contains(part.path(in: square).boundingRect), "\(part)")
        }
    }
}
