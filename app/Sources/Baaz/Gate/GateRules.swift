// What can be decided here, at once and without the network. Pass is for what cannot send, pay or delete;
// ask is for what plainly may, whatever a model would say. The rest is unclear, and the brain rates it.
// What an app does not describe is unclear too: the brain knows the request, and asking about every
// nameless thing made Baaz stop in the middle of plain searches.

import Foundation

enum GateRules {
    enum Verdict: Equatable { case pass, ask, unclear }

    static func judge(_ deed: Deed, at place: Place) -> Verdict { FinderHabits.isHarmless(deed, at: place) ? .pass : CalmApps.settles(strict(deed, at: place), deed, at: place) }

    private static func strict(_ deed: Deed, at place: Place) -> Verdict {
        switch deed {
        case .press: press(place)
        case .drop(let from): drop(from, on: place)
        case .key(let chord): alone(chord) ?? key(chord, at: place)
        case .write: write(place)
        }
    }

    /// What is asked about even when the user's own words were an order to do it.
    static func isGrave(_ deed: Deed, at place: Place) -> Bool {
        if Risky.isGrave(place.dialog) { return true }
        switch deed {
        case .press: return Risky.isGrave(place.spot.label)
        case .key(let chord):
            if ["backspace", "delete", "d"].contains(chord.key) { return true }
            return chord.key == "return" && (Risky.isGrave(place.defaultButton) || !place.spot.isField && Risky.isGrave(place.spot.label))
        case .write, .drop: return true
        }
    }

    // The mouse

    private static func press(_ place: Place) -> Verdict {
        let spot = place.spot
        switch spot.sort {
        case .unknown: return Risky.isRisky(dialog: place.dialog) ? .ask : .unclear
        case .background: return .pass
        case .control: break
        }
        if place.hasOneButton, spot.role == "AXButton", ["ok", "close", "got it", "done", "ठीक है"].contains(spot.label.lowercased()) { return .pass }
        if spot.isField || spot.role == "AXDateField" || spot.role == "AXTimeField" || quiet.contains(spot.role) || quiet.contains(spot.subrole) { return .pass }
        if spot.label.isEmpty { return Risky.isRisky(dialog: place.dialog) ? .ask : .unclear }
        // Over a file that is there already; in a text "Replace" has no dialog, and ⌘Z brings it back.
        if !place.dialog.isEmpty, !Set(Spelling.words(spot.label)).isDisjoint(with: ["replace", "overwrite", "revert"]) { return .ask }
        if spot.isContent, !Risky.isRisky(dialog: place.dialog) { return .unclear }
        if PageNames.isInnocent(place) { return .unclear }
        // The little cross at the end of a field empties only that field.
        if spot.emptiesField, !Risky.isRisky(dialog: place.dialog) { return .unclear }
        return Risky.needsYes(label: spot.label, called: spot.label, role: spot.role, isField: false, dialog: place.dialog) ? .ask : .unclear
    }

    /// Opening a menu, moving a slider or closing a window does nothing that lasts; an app that would
    /// lose something asks by itself.
    static let quiet: Set<String> = [
        "AXMenuBarItem", "AXDockItem", "AXScrollBar", "AXValueIndicator", "AXSlider", "AXSplitter", "AXDisclosureTriangle", "AXTab", "AXTabButton",
        "AXCloseButton", "AXMinimizeButton", "AXZoomButton", "AXFullScreenButton", "AXIncrementArrow", "AXDecrementArrow",
    ]

    private static func drop(_ from: Place, on place: Place) -> Verdict {
        if Risky.namesBin(place.spot.label) || Risky.names(place.spot.label) && !place.spot.isContent || Risky.names(from.spot.label) && !from.spot.isContent { return .ask }
        // Selecting text, moving a slider, or moving about on one and the same thing.
        if from.spot.sort != .unknown, from.isSameThing(as: place) || from.spot.isField || from.spot.role == "AXStaticText" && place.pid == from.pid || sliding.contains(from.spot.role) { return .pass }
        return .unclear
    }

    private static let sliding: Set<String> = ["AXSlider", "AXScrollBar", "AXValueIndicator", "AXSplitter"]

    // The keyboard

    /// Keys that mean the same wherever they land; nil when it depends on where that is.
    static func alone(_ chord: Chord) -> Verdict? {
        let key = chord.key, held = chord.held
        if key == "q", held.contains("cmd") { return .ask }
        if key == "escape" { return held.isSuperset(of: ["cmd", "alt", "shift"]) ? .ask : .pass }
        if ["left", "right", "up", "down", "home", "end", "page_up", "page_down", "tab"].contains(key) { return .pass }
        if key == "space", !held.isDisjoint(with: ["cmd", "alt", "ctrl"]) { return .pass }
        if held == ["cmd"], usual.contains(key) { return .pass }
        if held == ["cmd", "shift"], usualShifted.contains(key) { return .pass }
        return nil
    }

    private static let usual = Set("acvxzfgltnwmhopsbiru0123456789=-+[],`".map(String.init))
    private static let usualShifted = Set("ztngw345=+[]".map(String.init))

    private static func key(_ chord: Chord, at place: Place) -> Verdict {
        let spot = place.spot
        switch chord.key {
        case "return": return returns(chord, at: place)
        case "backspace", "delete":
            if Risky.needsYes(keys: chord.keys, in: place.app) { return .ask }
            return spot.isField ? .pass : spot.sort == .unknown ? .unclear : .ask  // elsewhere it deletes what is selected
        case "space":
            if spot.isField { return .pass }
            return spot.sort == .background && !Risky.isRisky(dialog: place.dialog) ? .pass : press(place)
        default: break
        }
        if Risky.needsYes(keys: chord.keys, in: place.app) { return .ask }
        if chord.key == "d", chord.held.contains("cmd"), !place.dialog.isEmpty { return .ask }  // "Don't save"
        return chord.writes ? write(place) : .unclear
    }

    private static func returns(_ chord: Chord, at place: Place) -> Verdict {
        let spot = place.spot
        if place.app.lowercased() == AppHabits.spotlight { return .pass }
        // In Finder it begins or ends a new name, or goes to the folder that was written; ⌘↓ is what opens.
        if AppHabits.isFinder(place.app), chord.held.isEmpty, place.dialog.isEmpty && spot.role != "AXButton" || spot.isField && !Risky.isRisky(dialog: place.dialog) { return .pass }
        if Risky.needsYes(keys: chord.keys, in: place.app) || AppHabits.isTerminal(place.app) || Risky.isRisky(dialog: place.dialog) { return .ask }
        if spot.isSecure { return .unclear }
        if spot.isField {
            if AppHabits.isBrowser(place.app), !spot.inPage { return .pass }  // the address bar
            if spot.inPage, let site = place.sites.first, AssistantSites.has(site) { return .pass }
            if place.sites.contains(where: ChatSites.has) { return spot.isSearch ? .pass : .ask }
            if spot.isSearch { return .pass }
            // In a page a big field may be a chat, where Return sends, or a letter, where it does not.
            if spot.hasManyLines, spot.inPage, let site = place.sites.first, !commenting(spot), SearchSites.has(site) || SearchSites.soundsLikeOne(spot.label) { return .pass }
            if spot.hasManyLines { return spot.inPage ? (commenting(spot) ? .ask : .unclear) : ChatSites.soundsLikeOne(spot.label) ? .unclear : .pass }
        } else if spot.sort == .control { return press(place) }
        if !place.defaultButton.isEmpty { return Risky.names(place.defaultButton) ? .ask : .unclear }
        return .unclear
    }

    /// A field may say both, as “Search comments or reply” does; then it is asked about.
    private static func commenting(_ spot: Spot) -> Bool { !Set(Spelling.words(spot.label)).isDisjoint(with: ["comment", "comments", "reply", "message", "टिप्पणी"]) }

    private static func write(_ place: Place) -> Verdict {
        if place.spot.isSecure { return .ask }
        // The day, month or year in a date box takes only digits.
        if place.spot.inPage, ["AXIncrementor", "AXDateField", "AXTimeField", "AXDateTimeArea"].contains(place.spot.role) { return .pass }
        return place.spot.isField ? .pass : .unclear  // letters are shortcuts there
    }
}
