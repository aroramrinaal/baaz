// Where an action would land: the app, the window, what its dialog says, and the thing itself.

import CoreGraphics

struct Place: Equatable {
    var pid: pid_t = 0
    /// The bundle identifier, and the name people know.
    var app = "", appName = ""
    var window = ""
    /// The hosts of the pages it is in, the outermost first.
    var sites: [String] = []
    /// What a dialog in front says; empty when there is none.
    var dialog = ""
    /// The button that Return presses in this window.
    var defaultButton = ""
    var spot = Spot()
    /// The dialog only tells something: there is nothing in it to choose.
    var hasOneButton = false
    /// In Finder's question for a path, which only shows a place.
    var isPathQuestion = false
    /// The files that are chosen in Finder, which a key would be about.
    var chosen: [String] = []
    /// One of the user's own bookmarks, in the bar of a browser.
    var isBookmark = false
    /// The page of System Settings, as its sidebar calls it.
    var section = ""
    /// The Dock icon whose menu this is in.
    var about = ""

    /// For the model: a password field has no name, and a text no more than its beginning.
    var words: String {
        guard spot.sort == .control else { return spot.sort == .background ? "an empty part of \(appName)" : "" }
        let name = spot.label.isEmpty || spot.isSecure ? "a \(spot.kind) without a name" : "the \(spot.kind) “\(spot.label.prefix(60))”"
        return name + (about.isEmpty ? " in \(appName)" : " in the Dock menu of \(about)")
    }

    /// Whether what was approved is still what is there. A counter in a title may go on counting.
    func isSame(as other: Place) -> Bool {
        pid == other.pid && app == other.app && sites == other.sites && dialog == other.dialog && about == other.about && defaultButton == other.defaultButton
            && Self.still(window) == Self.still(other.window) && spot.sort == other.spot.sort && isSameThing(as: other)
    }

    /// The same thing on the screen, whatever else changed.
    func isSameThing(as other: Place) -> Bool {
        pid == other.pid && spot.role == other.spot.role && spot.label == other.spot.label && spot.isSecure == other.spot.isSecure && spot.identity == other.spot.identity
    }

    private static func still(_ title: String) -> String { title.filter { !$0.isNumber && !"()[]•●*".contains($0) }.trimmingCharacters(in: .whitespaces) }
}
