// The user's bookmarks and saved tab groups. To the model they were buttons like any other: looking for the menu
// "Trips" in a page it pressed one, and a private document stood on the screen. They are pressed only when the user
// speaks of them, wherever the click came from.

import ApplicationServices
import Foundation

enum BookmarkHabits {
    static let layer = "bookmarks"
    static let uncalled = "that is one of the user's own bookmarks, and they did not speak of it. What the page offers is in the page: find! its words there"

    /// Whether a bar of a browser holds bookmarks. By its class, since its name differs between languages.
    static func isBar(_ element: AXUIElement, role: String) -> Bool {
        guard role == "AXToolbar", let classes = AXRead.value(element, "AXDOMClassList") as? [String] else { return false }
        return !Set(classes).isDisjoint(with: ["BookmarkBarView", "SavedTabGroupBar"])
    }

    static func isUncalledFor(_ deed: Deed, at place: Place, _ naming: Naming) -> Bool {
        guard place.isBookmark, case .press = deed else { return false }
        return !naming.mentions(place.spot.label)
    }
}
