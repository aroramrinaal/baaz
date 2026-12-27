// What in a browser is only going about: links, tabs, menus, boxes to tick, "Next", "Play", "Add to cart". The fixed
// rules have already stopped at names that send, pay, delete or sign out, so the decision model is left with the rest:
// buttons that agree to something, and names that say too little.
// After the consequence rules of Benson and the lists of harmless names in Freefall and Opensky (saadkamal).

import Foundation

enum CalmPages {
    static func isHarmless(_ deed: Deed, at place: Place) -> Bool {
        guard AppHabits.isBrowser(place.app), place.spot.sort == .control, !place.spot.isSecure, !Risky.isRisky(dialog: place.dialog) else { return false }
        switch deed {
        case .press(let kind): return kind != "middle" && isCalm(place)
        // In a page Return and the space bar press what has the keyboard.
        case .key(let chord): return ["return", "space"].contains(chord.key) && chord.held.isEmpty && !place.spot.isField && isCalm(place)
        case .write, .drop: return false
        }
    }

    private static func isCalm(_ place: Place) -> Bool {
        let spot = place.spot, words = Spelling.words(spot.label).map { BorrowedWords.latin[$0] ?? $0 }
        // The browser's own buttons, but not its questions, such as the one for the camera.
        if !spot.inPage { return place.dialog.isEmpty && !Naming.agrees(spot.label) && !words.isEmpty }
        if Naming.agrees(spot.label) { return isAboutCookies(words, place.dialog) }
        if Self.going.contains(spot.role) || Self.going.contains(spot.subrole) { return !words.isEmpty || spot.role != "AXImage" }
        guard !words.isEmpty else { return false }
        if spot.role != "AXButton" { return true }  // rows, texts and headings that can be pressed
        if words.allSatisfy(Self.assenting.contains) { return !place.sites.contains(where: decides) }
        return words.count > 6 || !Self.calm.isDisjoint(with: words) || words.allSatisfy { Int($0) != nil }
    }

    /// "Accept all" in a banner about cookies agrees to nothing that matters.
    private static func isAboutCookies(_ words: [String], _ dialog: String) -> Bool {
        let around = Set(Spelling.words(dialog))
        return !Set(words).isDisjoint(with: ["accept", "agree", "allow"]) && (words.contains("cookies") || !around.isDisjoint(with: ["cookie", "cookies"])) && !words.contains("location") && !words.contains("notifications")
    }

    /// Where "Continue" may hand an account or access to somebody.
    private static func decides(_ host: String) -> Bool {
        let host = host.lowercased()
        return ["accounts.", "login.", "auth.", "signin.", "sso.", "id.", "oauth.", "checkout.", "pay.", "payments.", "appleid.", "consent."].contains(where: host.hasPrefix)
    }

    private static func plain(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Spelling.plain(String($0)) }) }
    private static let going: Set<String> = ["AXLink", "AXTab", "AXTabButton", "AXRadioButton", "AXCheckBox", "AXSwitch", "AXPopUpButton", "AXMenuButton", "AXComboBox", "AXMenuItem", "AXDisclosureTriangle", "AXImage", "AXIncrementor", "AXToggle"]
    private static let assenting = plain("ok okay yes continue next proceed done finish got it i understand go ahead start ठीक है हाँ जारी रखें अगला")
    private static let calm = plain("""
        search find look go next previous prev back forward close cancel dismiss skip later no not reject decline show hide view see open expand collapse more less all menu filter filters sort \
        play pause resume stop mute unmute replay rewind captions subtitles cc speed quality settings fullscreen full screen theater volume seek zoom refresh reload retry load loading \
        add bag cart basket cartadd wishlist save saved bookmark like unlike select choose pick change edit new create compose write copy print download preview details calendar date dates month year week today day \
        page pages first last top bottom up down left right home help language translate read listen map list grid tab tabs options tools increase decrease plus minus quantity apply-filters clear reset sign login \
        price size colour color from departure return passengers guests rooms explore learn try check toggle switch theme dark light share-link link expand history name title edit done update recalculate calculate generate convert
        """).subtracting(["reset", "clear"])
}
