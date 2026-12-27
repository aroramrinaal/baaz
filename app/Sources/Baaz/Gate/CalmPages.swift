// What in a browser is only going about: links, tabs, menus, boxes to tick, "Next", "Play", "Monday 16:30". The fixed
// rules have already stopped at names that send, pay, delete or sign out. Of the rest only buttons that commit the user
// to something ("Allow", "Create account", "Start trial") are left to the decision model, and those that say nothing:
// asked about every unknown name, it was against opening a chat and choosing a time.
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
        if commits(words) { return false }
        // A long one is a card or a row with a text in it; a short one in a script it does not know may mean anything.
        return words.count >= 5 || !spot.label.unicodeScalars.contains { $0.properties.isAlphabetic && $0.value > 0x24F } || words.allSatisfy { $0.allSatisfy(\.isNumber) }
    }

    /// Whether a button commits the user to something. In a long name only its beginning says what it does.
    static func commits(_ words: [String]) -> Bool {
        let head = words.count >= 5 ? Array(words.prefix(4)) : words, line = " " + head.joined(separator: " ") + " "
        return !committing.isDisjoint(with: head) || commitments.contains { line.contains(" \($0) ") }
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
    private static let committing = plain("register signup bid vote trial upgrade renew hire call dial leave quit archive unfollow approve claim redeem reserve sign apply submit publish launch charge refund cancel-plan rsvp enrol enroll wallet password permanently leave deactivate disconnect unlink downgrade")
    private static let commitments = ["create account", "create an account", "create my account", "open account", "sign up", "go live", "start free", "request access", "make public", "cancel subscription", "cancel plan", "cancel order", "cancel booking", "end call", "join call", "join meeting"]
}
