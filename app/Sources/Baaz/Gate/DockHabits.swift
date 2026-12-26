// The menus of the Dock's icons. Taking an icon out of the Dock deletes nothing, so the user's own words are
// enough for it, but only for the icon they named: with another one Baaz asks, and says which it is.

import Foundation

enum DockHabits {
    private static let harmless: Set<String> = ["options", "show recents", "show all windows", "keep in dock", "show in finder", "open", "hide", "show"]

    static func isFree(_ deed: Deed, at place: Place, request: String) -> Bool {
        guard case .press = deed, place.spot.isMenuItem, !place.about.isEmpty, place.dialog.isEmpty else { return false }
        let label = place.spot.label.lowercased()
        if harmless.contains(label) { return true }
        let named = Spelling.key(place.about)
        return label == "remove from dock" && !named.isEmpty && Spelling.key(request).contains(named)
    }
}
