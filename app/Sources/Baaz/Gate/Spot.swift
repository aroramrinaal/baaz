// What is at a point, or has the keyboard, in plain values: nothing of the screen is needed to judge it.
// What a field holds is never part of it, and of a password field not even its name.

import CoreGraphics

struct Spot: Equatable {
    enum Sort {
        /// Something with a name or a job of its own.
        case control
        /// An empty part of a page or window whose other parts are described.
        case background
        /// The app does not say what is there.
        case unknown
    }

    var sort = Sort.unknown
    var role = "", subrole = "", label = ""
    var isSecure = false
    /// In a web page, rather than in the app around it.
    var inPage = false
    /// Tells one "Delete" from the next one in a list.
    var identity = 0
    var frame = CGRect.zero

    var kind: String { sort == .control ? Control.kind(role: subrole == "AXTabButton" ? subrole : role, isSecure: isSecure) : sort == .background ? "empty area" : "unknown" }
    var isField: Bool { sort == .control && (isSecure || Control.fields.contains(role)) }
    var isSearch: Bool { role == "AXSearchField" || subrole == "AXSearchField" }
    var hasManyLines: Bool { role == "AXTextArea" }
    var emptiesField: Bool {
        role == "AXButton" && frame.width > 0 && max(frame.width, frame.height) <= 30 && ["clear", "clear text", "clear search", "clear field", "cancel search"].contains(label.lowercased())
    }
    var isMenuItem: Bool { role == "AXMenuItem" }

    /// Rows, pictures and running text show what somebody wrote. In a long one a risky word is content,
    /// not what a click does; two or three words may well be a button in disguise.
    var isContent: Bool {
        let words = label.split(whereSeparator: \.isWhitespace).count
        if ["AXRow", "AXCell", "AXStaticText", "AXHeading", "AXImage", "AXGroup"].contains(role) { return words > 3 }
        return role == "AXLink" && words > 8
    }
}
