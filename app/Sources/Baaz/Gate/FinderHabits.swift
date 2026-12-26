// What in Finder changes nothing, or nothing that ⌘Z does not bring back: choosing a file, making a folder, a
// copy or a zip. Opening is left to the brain's check, since a file may be a program, and the bin always asks.

import Foundation

enum FinderHabits {
    private static let files: Set<String> = ["AXImage", "AXStaticText", "AXTextField", "AXCell", "AXRow"]
    private static let harmless: Set<String> = [
        "duplicate", "new folder", "new finder window", "new tab", "get info", "rename", "make alias", "quick look", "show original", "copy", "paste", "move item here", "select all", "undo", "clean up",
        "as icons", "as list", "as columns", "as gallery",
    ]

    static func isHarmless(_ deed: Deed, at place: Place) -> Bool {
        guard AppHabits.isFinder(place.app), place.dialog.isEmpty else { return false }
        switch deed {
        case .press("click") where place.spot.sort == .control:
            if files.contains(place.spot.role) { return true }
            let words = place.spot.label.lowercased().replacingOccurrences(of: "…", with: "")
            return place.spot.isMenuItem && (harmless.contains(words) || words.hasPrefix("compress") || words.hasPrefix("new folder with"))
        // ⌘D makes a copy, and ⌥⌘V moves what was copied.
        case .key(let chord): return chord.key == "d" && chord.held == ["cmd"] || chord.key == "v" && chord.held == ["cmd", "alt"]
        default: return false
        }
    }
}
