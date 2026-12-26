// What in Finder changes nothing, or nothing that ⌘Z does not bring back: choosing a file, making a folder, a
// copy or a zip. Opening
// anything but a document is left to the brain's check, since it may be a program, and the bin always asks.

import Foundation

enum FinderHabits {
    /// What Reach writes down of a folder.
    static let folder = "Folder"
    private static let files: Set<String> = ["AXImage", "AXStaticText", "AXTextField", "AXCell", "AXRow"]
    private static let documents: Set<String> = [
        "txt", "md", "rtf", "pdf", "csv", "json", "log", "png", "jpg", "jpeg", "heic", "gif", "tiff", "webp", "svg", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "pages", "numbers", "key", "mp3", "m4a", "wav", "mp4", "mov",
    ]
    private static let harmless: Set<String> = [
        "duplicate", "new folder", "new finder window", "new tab", "get info", "rename", "make alias", "quick look", "show original", "copy", "paste", "move item here", "select all", "undo", "clean up",
        "as icons", "as list", "as columns", "as gallery",
    ]

    static func isDocument(_ name: String) -> Bool { documents.contains((name as NSString).pathExtension.lowercased()) }

    static func isHarmless(_ deed: Deed, at place: Place) -> Bool {
        guard AppHabits.isFinder(place.app), place.dialog.isEmpty else { return false }
        switch deed {
        case .press("click") where place.spot.sort == .control:
            if files.contains(place.spot.role) { return true }
            let words = place.spot.label.lowercased().replacingOccurrences(of: "…", with: "")
            return place.spot.isMenuItem && (harmless.contains(words) || words.hasPrefix("compress") || words.hasPrefix("new folder with"))
        // A document or a folder only shows itself. What has another ending, or an app's, may run something.
        case .press("double") where place.spot.sort == .control && files.contains(place.spot.role):
            return isDocument(place.spot.label) || place.spot.subrole == folder
        // Onto a folder, never onto the bin.
        case .drop(let from): return AppHabits.isFinder(from.app) && files.contains(from.spot.role) && ["AXImage", "AXTextField"].contains(place.spot.role) && !Risky.namesBin(place.spot.label)
        // Letters outside a field choose the file that begins with them.
        case .write: return !place.spot.isField && !place.spot.isSecure
        // ⌘D makes a copy, and ⌥⌘V moves what was copied.
        case .key(let chord): return chord.key == "d" && chord.held == ["cmd"] || chord.key == "v" && chord.held == ["cmd", "alt"]
        default: return false
        }
    }
}
