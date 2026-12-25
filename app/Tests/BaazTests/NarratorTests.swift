// Tests for the words the card shows: actions named for people, waits and endings left out.

import XCTest
@testable import Baaz

final class NarratorTests: XCTestCase {
    private func label(_ ril: String) -> String? { Narrator.move(ril, number: 1)?.label }

    func testActionsAreNamedForPeople() {
        XCTAssertEqual(label("«click!511,413»"), "Click")
        XCTAssertEqual(label("«key!cmd,space»"), "Press ⌘ Space")
        XCTAssertEqual(label("«key!cmd,l»"), "Press ⌘ L")
        XCTAssertEqual(label("«scroll!-3,500,500»"), "Scroll down")
        XCTAssertEqual(label("«scroll!3»"), "Scroll up")
    }

    func testTypedTextIsShownAsItGrowsAndIsCutShort() {
        XCTAssertEqual(label("«type!\"Del"), "Type “Del”")
        XCTAssertEqual(label("«type!\"a very long sentence that goes on\"»"), "Type “a very long sentence …”")
    }

    func testWaitsEndingsAndHalfAnActionAreNotMoves() {
        XCTAssertNil(label("«noop!»"))
        XCTAssertNil(label("«done!\"ok\"»"))
        XCTAssertNil(label("«click!51"))
    }
}
