// Tests for the streaming RIL reader: events, typed text pieces, held keys and escapes.
// Also checks Hands.problem and Model.ending, which turn parsed steps into words for the user.

import XCTest
@testable import Baaz

final class RilTests: XCTestCase {
    private func steps(_ pieces: String...) -> [Step] {
        var reader = RilReader()
        return pieces.flatMap { reader.feed(Substring($0)) }
    }

    func testAnEventIsHandedOutAtItsEnd() {
        XCTAssertEqual(steps("«click!511,", "413"), [])
        XCTAssertEqual(steps("«click!511,", "413»"), [.event("click", ["511", "413"], [])])
    }

    func testTypedTextIsHandedOutAsItArrives() {
        XCTAssertEqual(steps("«type!\"Hel", "lo\"»"), [.text("Hel"), .text("lo")])
    }

    func testHeldKeysAndEscapes() {
        XCTAssertEqual(steps("«click!1,2,(shift,)»"), [.event("click", ["1", "2"], ["shift"])])
        XCTAssertEqual(steps("«done!\"a \\\"b\\\"\\n\"»"), [.event("done", ["a \"b\"\n"], [])])
    }

    func testWhatCannotBeCarriedOutIsNamed() {
        XCTAssertNil(Hands.problem(.event("click", ["1", "2"], [])))
        XCTAssertNotNil(Hands.problem(.event("click", ["abc", "2"], [])))
        XCTAssertEqual(Hands.problem(.event("fly", [], [])), "there is no event fly")
    }

    @MainActor func testTheEndingToldToTheUser() {
        XCTAssertEqual(Model.ending("«done!\"Opened Chrome\"»")?.text, "Opened Chrome")
        XCTAssertEqual(Model.ending("«fail!»")?.failed, true)
        XCTAssertEqual(Model.ending("«fail!»")?.text, "Could not do it")
        XCTAssertEqual(Model.ending("«done!\"\"»")?.text, "")
        XCTAssertNil(Model.ending("«click!1,2»"))
    }
}
