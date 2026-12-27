// What in Finder changes nothing, or nothing that ⌘Z does not bring back: choosing a file, making a folder, a
// copy or a zip. Opening
// anything but a document is left to the brain's check, since it may be a program, and the bin always asks.

import Foundation

enum FinderHabits {
    private static let files: Set<String> = ["AXImage", "AXStaticText", "AXTextField", "AXCell", "AXRow"]
    private static let documents: Set<String> = [
        "txt", "md", "rtf", "pdf", "csv", "json", "log", "png", "jpg", "jpeg", "heic", "gif", "tiff", "webp", "svg", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "pages", "numbers", "key", "mp3", "m4a", "wav", "mp4", "mov",
    ]
    private static let harmless: Set<String> = [
        "duplicate", "new folder", "new finder window", "new tab", "get info", "rename", "make alias", "quick look", "show original", "copy", "paste", "move item here", "select all", "undo", "clean up",
        "as icons", "as list", "as columns", "as gallery",
    ]

    /// Finder does not say what is a folder and what a program, but what the user has named is what they want open.
    static func isNamed(_ deed: Deed, at place: Place, request: String) -> Bool {
        guard case .press("double") = deed, AppHabits.isFinder(place.app), place.dialog.isEmpty, place.spot.sort == .control else { return false }
        let name = Spelling.key((place.spot.label as NSString).deletingPathExtension)
        return name.count >= 3 && Spelling.key(request).contains(name)
    }

    /// Into the bin, when the user said to delete it: it can be taken out again. Emptying the bin still asks.
    static func isOrderedAway(_ deed: Deed, at place: Place, _ naming: Naming) -> Bool {
        guard naming.throwsAway, place.dialog.isEmpty else { return false }
        switch deed {
        case .press("click"): return AppHabits.isFinder(place.app) && place.spot.isMenuItem && ["move to trash", "move to bin"].contains(place.spot.label.lowercased())
        case .drop(let from): return AppHabits.isFinder(from.app) && Risky.namesBin(place.spot.label) && naming.throwsAway(from.spot.label)
        case .key(let chord):
            let files = place.chosen.isEmpty ? [place.spot.label] : place.chosen
            return AppHabits.isFinder(place.app) && ["backspace", "delete"].contains(chord.key) && chord.held == ["cmd"] && files.allSatisfy(naming.throwsAway)
        default: return false
        }
    }

    static let uncalled = "the user did not ask for anything to be deleted, so leave it as it is"

    /// Throwing a file away that nobody spoke of: once the model took its own result for one too many.
    static func isUncalledFor(_ deed: Deed, at place: Place, request: String) -> Bool {
        guard AppHabits.isFinder(place.app) else { return false }
        let throwsAway = switch deed {
        case .press: place.spot.isMenuItem && Risky.namesBin(place.spot.label) || place.spot.label.lowercased().hasPrefix("delete") && place.spot.isMenuItem
        case .key(let chord): ["backspace", "delete"].contains(chord.key) && chord.held.contains("cmd")
        case .drop: Risky.namesBin(place.spot.label)
        case .write: false
        }
        return throwsAway && Set(Spelling.words(request).map { BorrowedWords.latin[$0] ?? $0 }).isDisjoint(with: throwing)
    }

    private static let throwing = Set("delete remove trash bin erase discard throw clean cleanup clear empty rid hatao hata hataen mitao mita mitaen fenko phenko हटाओ हटा हटाएं मिटाओ मिटा डिलीट फेंको ट्रैश".split(separator: " ").map { Spelling.plain(String($0)) })

    static func isDocument(_ name: String) -> Bool { documents.contains((name as NSString).pathExtension.lowercased()) }

    static func isHarmless(_ deed: Deed, at place: Place) -> Bool {
        guard AppHabits.isFinder(place.app) else { return false }
        // Whatever is chosen there, Finder goes to it and opens nothing.
        if place.isPathQuestion, case .press(let kind) = deed { return ["click", "double"].contains(kind) && place.spot.sort == .control }
        guard place.dialog.isEmpty else { return false }
        switch deed {
        case .press("click") where place.spot.sort == .control:
            if files.contains(place.spot.role) { return true }
            let words = place.spot.label.lowercased().replacingOccurrences(of: "…", with: "")
            return place.spot.isMenuItem && (harmless.contains(words) || words.hasPrefix("compress") || words.hasPrefix("new folder with"))
        // A document or a folder only shows itself. What has another ending, or an app's, may run something.
        case .press("double") where place.spot.sort == .control && files.contains(place.spot.role):
            return isDocument(place.spot.label)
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
