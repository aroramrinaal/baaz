// What the user's own words already allow. "Priya ko hi bhejo" is the yes to pressing Send, and asking
// again only gets in the way. Read from the request alone, never from the screen or the model. Money and
// deleting are not decided here: GateRules.isGrave still asks about those.

import Foundation

struct Order: Equatable {
    /// To send, post or tell somebody; to commit, push or run; to close; to look something up.
    private(set) var sends = false, works = false, closes = false, searches = false
    /// The user spoke of a command or a terminal, or was in one. Commands are not a way to do what was asked of apps.
    private(set) var commands = false
    /// What the user has named to be pressed or thrown away.
    private(set) var naming = Naming()

    init(_ request: String = "", inTerminal: Bool = false) {
        let words = Word.split(request).map { $0.quoted ? "" : Self.unglued($0.plain) }
        let line = " " + words.joined(separator: " ") + " "
        searches = words.indices.contains { Self.searching.contains(words[$0]) && !Self.isForbidden(words, at: $0) }
        commands = inTerminal || !Self.shell.isDisjoint(with: words)
        // "Delete the old draft" names a file; only sending waits for more when a draft is spoken of.
        if !Self.waits.contains(where: { line.contains(" \($0) ") }) { naming = Naming(words) { Self.isForbidden(words, at: $0) } }
        guard !(Self.waits + Self.drafting).contains(where: { line.contains(" \($0) ") }) else { return }
        // "Write to Priya, but don't send it" takes back whatever else sounded like an order.
        if words.indices.contains(where: { Self.sending.contains(words[$0]) && Self.isForbidden(words, at: $0) }) { return }
        for (place, word) in words.enumerated() where !Self.isForbidden(words, at: place) {
            let isVerb = Self.isVerb(words, at: place)
            if Self.sending.contains(word) || Self.sendingAsVerb.contains(word) && isVerb || Self.tells(words, at: place) { sends = true }
            if Self.working.contains(word) || word == "commit" && isVerb { works = true }
            if Self.closing.contains(word) { closes = true }
        }
        // "1500 rupaye bhejo" is a payment, whatever the button is called.
        if !Self.money.isDisjoint(with: words) || request.contains("₹") { sends = false }
    }

    /// `typed` is what the model has written since the last Return or click.
    func covers(_ deed: Deed, at place: Place, typed: String) -> Bool {
        switch deed {
        case .press:
            let label = Set(Spelling.words(place.spot.label).map { BorrowedWords.latin[$0] ?? $0 })
            if label.isEmpty { return sends && place.spot.sort == .control && Self.isChat(place) }
            if sends && !label.isDisjoint(with: Risky.sending) || works && !label.isDisjoint(with: Self.workButtons) { return true }
            // "Write a commit message" names the button, but does not mean it.
            guard label.isDisjoint(with: Self.workButtons) else { return naming.isOrdered(place.spot.label) }
            return (!Risky.names(place.spot.label) || PageNames.isInnocent(place)) && !Risky.isRisky(dialog: place.dialog) && naming.covers(place.spot.label)
        case .key(let chord) where chord.key == "return":
            if AppHabits.isTerminal(place.app) { return typed.isEmpty ? works : (works || commands) && !ShellRisk.isRisky(typed) }
            if place.spot.sort == .control, !place.spot.isField { return covers(.press("click"), at: place, typed: typed) }
            if searches, Self.isLookup(place) { return true }
            return sends || works && Set(Spelling.words(place.spot.label)).contains("commit")
        case .key(let chord): return chord.key == "q" && closes
        case .write, .drop: return false
        }
    }

    /// Whether the user said to do just this, so that even a risky name needs no question: "click Post", "delete the
    /// task print the posters". Not for money, nor when a dialog says that more hangs on it.
    func names(_ deed: Deed, at place: Place) -> Bool {
        guard case .press("click") = deed, place.spot.sort == .control, !place.spot.isSecure, !Risky.isRisky(dialog: place.dialog), !Risky.isAboutMoney(place.spot.label) else { return false }
        return naming.isOrdered(place.spot.label) || naming.deletes(place.spot.label)
    }

    /// Speech recognition writes "andpush".
    private static func unglued(_ word: String) -> String {
        let rest = String(word.dropFirst(3))
        return word.hasPrefix("and") && (sending.contains(rest) || working.contains(rest) || rest == "commit") ? rest : word
    }

    /// Return in a browser after "search for …": in the address bar or a search box it only searches, also
    /// when the browser does not say what has the keyboard. Never where it would reach other people.
    private static func isLookup(_ place: Place) -> Bool {
        guard AppHabits.isBrowser(place.app), place.dialog.isEmpty, !place.spot.isSecure, !isChat(place), !Risky.names(place.defaultButton) else { return false }
        if place.spot.sort == .unknown { return place.sites.isEmpty }
        let words = Set(Spelling.words(place.spot.label).map { BorrowedWords.latin[$0] ?? $0 })
        return place.spot.isField && words.isDisjoint(with: ["comment", "comments", "reply", "message", "mail", "email", "post", "टिप्पणी"])
    }

    private static func isChat(_ place: Place) -> Bool { AppHabits.isMessenger(place.app) || place.sites.contains(where: ChatSites.has) }

    /// "Post this" and "post karo", but not "a post" or "the last comment".
    private static func isVerb(_ words: [String], at place: Int) -> Bool {
        if place + 1 < words.count, Lexicon.look(up: words[place + 1])?.idea == .write { return false }  // "mail likho"
        if place == 0 || opening.contains(words[place - 1]) { return true }
        return place + 1 < words.count && Lexicon.doing.contains(words[place + 1])
    }

    /// "Tell Rahul", "Rahul ko bol do"; "tell me" and "mujhe bolo" are questions to Baaz.
    private static func tells(_ words: [String], at place: Int) -> Bool {
        if words[place] == "tell" { return place + 1 < words.count && !["me", "us"].contains(words[place + 1]) }
        guard saying.contains(words[place]) else { return false }
        let before = words[..<place]
        return before.contains { ["ko", "को"].contains($0) } && !before.contains { ["mujhe", "mujhko", "hame", "मुझे", "हमें"].contains($0) }
    }

    /// Only next to the verb: "tell him I am not coming" is to be sent.
    private static func isForbidden(_ words: [String], at place: Int) -> Bool {
        let before = words[max(0, place - 2)..<place], after = words[min(place + 1, words.count)..<min(place + 3, words.count)]
        if before.contains(where: { Lexicon.negating.contains($0) }) { return true }
        return after.enumerated().contains { ["mat", "nahi", "nahin", "मत", "नहीं"].contains($0.element) || $0.element == "na" && place + 1 + $0.offset < words.count - 1 }
    }

    private static func plain(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Spelling.plain(String($0)) }) }
    private static let opening = plain("and then please you aur phir to just now ab और फिर अब")
    private static let sending = plain("send resend publish submit forward bhejo bhejen bhejna bhej bhejdo bhejde भेजो भेजें भेज भेजना भेजिए भेजदो")
    private static let sendingAsVerb = plain("post tweet reply respond comment share message mail email सेंड पोस्ट रिप्लाई कमेंट शेयर")
    private static let saying = plain("bol bolo boldo keh kehdo kaho बोल बोलो कह कहो")
    private static let working = plain("push merge run start launch install execute deploy sync chalao chala chalu पुश चलाओ चला")
    private static let workButtons = plain("commit push sync run merge publish")
    private static let shell = plain("terminal command commands shell cli script type warp iterm ghostty kitty alacritty npm git ssh कमांड टर्मिनल")
    private static let searching = plain("search google lookup find look dhundo dhoondo dhundho dhoondho khojo khoj सर्च ढूंढो ढूँढो खोजो खोज गूगल")
    private static let closing = plain("close quit exit shut band bandh बंद")
    private static let money = plain("rs inr rupee rupees rupaye rupay rupya paise paisa money dollar dollars upi payment रुपये रुपए पैसे पैसा")
    private static let drafting = ["draft", "prepare", "taiyaar", "taiyar", "tayyar", "तैयार"].map(Spelling.plain)
    private static let waits = ["let me", "check first", "stop there", "pehle dikhao", "before sending", "before you send"].map(Spelling.plain)
}
