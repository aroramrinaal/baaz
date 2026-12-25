// Tests for a note's size: snug around short text, wrapped and taller for long text.
// The size decides where the note goes, so a wrong one puts it away from its place.

import XCTest
@testable import Baaz

@MainActor final class NoteTests: XCTestCase {
    private func size(_ text: String) -> CGSize { OverlayNotes.size(of: NoteView(text: text) {}) }

    func testAShortNoteIsOneLineAndSnug() {
        let short = size("Click here")
        XCTAssertLessThan(short.height, 70)
        XCTAssertLessThan(short.width, 160)
        XCTAssertGreaterThan(size("यहाँ क्लिक करें, then press Save").width, short.width)
    }

    func testALongNoteWrapsInsteadOfWidening() {
        let line = size("Click here").height
        let long = size(String(repeating: "and on it goes ", count: 12))
        XCTAssertLessThan(long.width, 380)
        XCTAssertGreaterThan(long.height, line + 30)
        XCTAssertLessThan(long.height, line * 4)
    }
}
