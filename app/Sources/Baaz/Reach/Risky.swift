// Labels that ask for care: pressing them sends, posts, pays, buys, deletes or signs out. Read in all
// three languages. One question too many is a small price, so the lists lean to asking.

import Foundation

enum Risky {
    /// `name` is how the request put it, since an icon's label may say nothing.
    static func needsYes(_ control: Control, called name: String, dialog: String) -> Bool {
        needsYes(label: control.label, called: name, role: control.role, isField: control.isField, dialog: dialog)
    }

    static func needsYes(label: String, called name: String, role: String, isField: Bool, dialog: String) -> Bool {
        // Going into a field or opening a menu does nothing yet.
        if isField || role == "AXMenuBarItem" { return false }
        if names(label) || names(name) { return true }
        // "OK" means whatever the dialog says.
        return isRisky(dialog: dialog) && !backsOut(label)
    }

    static func isRisky(dialog: String) -> Bool { !dialog.isEmpty && names(dialog) }

    static func names(_ label: String) -> Bool {
        let words = Spelling.words(label).map { BorrowedWords.latin[$0] ?? $0 }
        if words.contains(where: single.contains) { return true }
        let line = " " + words.joined(separator: " ") + " "
        return phrases.contains { line.contains(" \($0) ") }
    }

    /// Where dropped things are thrown away.
    static func namesBin(_ label: String) -> Bool { !bins.isDisjoint(with: Spelling.words(label)) }

    /// Keys that delete, send or sign out in most apps.
    static func needsYes(keys: [String], in app: String) -> Bool {
        let held = Set(keys.dropLast()), key = keys.last ?? ""
        if held.contains("ctrl"), key == "return" { return true }
        // Sends the letter in Mail.
        if key == "d", held.isSuperset(of: ["cmd", "shift"]), AppHabits.isMessenger(app) { return true }
        if held.contains("cmd") {
            if ["backspace", "delete"].contains(key) || (key == "q" && !held.isDisjoint(with: ["shift", "alt"])) { return true }
            if key == "return" { return true }
        }
        return key == "return" && AppHabits.isMessenger(app)
    }

    private static func backsOut(_ label: String) -> Bool {
        let words = Spelling.words(label).map { BorrowedWords.latin[$0] ?? $0 }
        return !Set(words).isDisjoint(with: ["cancel", "no", "keep", "back", "later", "dismiss", "close", "help", "रद्द", "नहीं", "radd", "nahi"])
    }

    private static func plain(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Spelling.plain(String($0)) }) }

    /// Paying, deleting, signing out and the like: asked about even when the user has asked for it.
    static func isGrave(_ label: String) -> Bool {
        let words = Set(Spelling.words(label).map { BorrowedWords.latin[$0] ?? $0 })
        if label.contains("₹") || !words.isDisjoint(with: single.subtracting(sending).subtracting(["merge", "deploy"])) { return true }
        return names(label) && words.isDisjoint(with: single)  // one of the phrases, such as "sign out"
    }

    static func isAboutMoney(_ label: String) -> Bool {
        label.contains(where: "₹$€£".contains) || !Set(Spelling.words(label).map { BorrowedWords.latin[$0] ?? $0 }).isDisjoint(with: money)
    }

    private static let money = plain("pay buy purchase order donate transfer withdraw kharido khareedo kharidein bhugtan भुगतान खरीदो खरीदें खरीदिए ऑर्डर ट्रांसफर")

    /// Those of the words below that only pass something on.
    static let sending = plain("send resend post publish tweet repost reply submit share forward bhejo bhejen bhejne bhejna bhej भेजो भेजें भेजे भेजिए भेजने भेजना भेज प्रकाशित साझा")

    private static let single = plain("""
        send resend post publish tweet repost reply submit share forward pay buy purchase order checkout subscribe unsubscribe donate transfer confirm \
        delete remove erase discard trash empty reset uninstall install deactivate wipe clear logout signout merge deploy withdraw book \
        bhejo bhejen bhejne bhejna bhej hatao hataen mitao mitaen kharido khareedo kharidein bhugtan nikalo \
        भेजो भेजें भेजे भेजिए भेजने भेजना भेज प्रकाशित साझा भुगतान खरीदो खरीदें ख़रीदें खरीदिए ऑर्डर हटाओ हटाएं हटाएँ हटाए हटाना हटा मिटाओ मिटाएं मिटाएँ मिटा जमा ट्रांसफर कन्फर्म रीसेट लॉगआउट साइनआउट
        """)
    private static let bins = plain("trash bin rubbish wastebasket ट्रैश बिन कूड़ेदान रद्दी")
    private static let phrases = ["sign out", "log out", "log off", "sign off", "empty bin", "don't save", "dont save", "don t save", "shut down", "turn off", "close account", "go live", "bahar niklo", "बाहर निकलें", "सेव न", "न सेव"].map(Spelling.plain)
}
