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

    /// Whether what was approved is still what is there. A counter in a title may go on counting.
    func isSame(as other: Place) -> Bool {
        pid == other.pid && app == other.app && sites == other.sites && dialog == other.dialog && defaultButton == other.defaultButton
            && Self.still(window) == Self.still(other.window) && spot.sort == other.spot.sort && isSameThing(as: other)
    }

    /// The same thing on the screen, whatever else changed.
    func isSameThing(as other: Place) -> Bool {
        pid == other.pid && spot.role == other.spot.role && spot.label == other.spot.label && spot.isSecure == other.spot.isSecure && spot.identity == other.spot.identity
    }

    private static func still(_ title: String) -> String { title.filter { !$0.isNumber && !"()[]•●*".contains($0) }.trimmingCharacters(in: .whitespaces) }
}
