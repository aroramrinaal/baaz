// Whether the user's own words name the very thing that is about to be pressed: "click Continue", "press the
// first account", "delete the task print the posters". Then their words were the yes, and a question would only ask
// for what has just been said. Read from the request alone; what a page or the model says never counts.
// That consent may come from the words of the user, and only from them, is an idea of Benson and Open Skydive.

import Foundation

struct Naming: Equatable {
    /// The words of the request that are not taken back.
    private var said: Set<String> = []
    /// "Press …", "… dabao": an order to press something.
    private var presses = false
    /// "The first one", "that button": the thing is meant without its name.
    private var points = false
    /// "Without asking".
    private(set) var trusts = false
    private(set) var throwsAway = false
    /// The words in their order, without the small ones; empty where one is taken back.
    private var line: [String] = []

    init(_ words: [String] = [], isForbidden: (Int) -> Bool = { _ in false }) {
        let line = " " + words.joined(separator: " ") + " "
        trusts = Self.trusting.contains { line.contains(" \($0) ") }
        for (place, word) in words.enumerated() {
            guard trusts || !isForbidden(place) else { self.line.append(""); continue }
            if !Self.small.contains(word) { self.line.append(word) }
            said.insert(word)
            if Self.pressing.contains(word) { presses = true }
            if Self.pointing.contains(word) { points = true }
            if Self.throwing.contains(word) { throwsAway = true }
        }
    }

    /// For what no fixed rule objects to.
    func covers(_ label: String) -> Bool {
        let words = Self.words(label)
        guard !words.isEmpty else { return false }
        let named = words.filter(has), careful = words.filter(Self.agreeing.contains)
        // Agreeing to something counts only when that very word was said.
        guard careful.allSatisfy(has) else { return false }
        if named.count == words.count { return true }
        // "Open the second result" says nothing about "Create account".
        if CalmPages.commits(Spelling.words(label)) { return false }
        if trusts { return true }
        guard presses else { return false }
        // Speech recognition hears "open Claude" as "open cloud".
        return points || words.count > 1 && named.count * 2 >= words.count
    }

    /// "Click Submit", "Post dabao": the whole name right beside the word for pressing.
    func isOrdered(_ label: String) -> Bool {
        let words = Self.words(label)
        guard !words.isEmpty, words.count <= 5, line.count > words.count else { return false }
        return line.indices.contains { at in
            guard Self.pressing.contains(line[at]) else { return false }
            let after = line[(at + 1)...].prefix(words.count), before = line[..<at].filter { !Self.linking.contains($0) }.suffix(words.count)
            return Array(after) == words || Array(before) == words
        }
    }

    /// "Delete Print the posters", when the user said to delete just that. A bare "Delete" says too little.
    func deletes(_ label: String) -> Bool {
        let words = Self.words(label), things = words.filter { !Self.throwing.contains($0) }
        guard throwsAway, things.count < words.count, things.contains(where: { !Self.sweeping.contains($0) }), Self.weighty.isDisjoint(with: things), Self.words(label, all: true).count <= 14 else { return false }
        return things.allSatisfy(has) && !Risky.names(things.joined(separator: " "))
    }

    /// Whether the user spoke of it at all, or of bookmarks.
    func mentions(_ name: String) -> Bool {
        !said.isDisjoint(with: Self.bookmarks) || Self.words(name).contains { $0.count > 2 && has($0) }
    }
    private static let bookmarks = plain("bookmark bookmarks favourite favourites favorite favorites बुकमार्क")

    /// Something in a request to throw it away, by at least one word of its name.
    func throwsAway(_ name: String) -> Bool { throwsAway && Self.words(name).contains { $0.count > 2 && has($0) } }

    private func has(_ word: String) -> Bool {
        if said.contains(word) { return true }
        // "Suggestions" and "suggestion"; never the short words, where one letter makes another word.
        return word.count > 4 && said.contains { $0.count > 4 && ($0.hasPrefix(word) || word.hasPrefix($0)) && abs($0.count - word.count) <= 2 }
    }

    private static func words(_ label: String, all: Bool = false) -> [String] {
        Spelling.words(label).map { BorrowedWords.latin[$0] ?? $0 }.filter { all || !small.contains($0) }
    }

    /// Whether a name speaks of agreeing, allowing or joining, which a passing remark should not settle.
    static func agrees(_ label: String) -> Bool { !agreeing.isDisjoint(with: Spelling.words(label).map { BorrowedWords.latin[$0] ?? $0 }) }

    private static func plain(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Spelling.plain(String($0)) }) }
    private static let small = plain("the a an to of in on and or for with your my this that it is button link")
    private static let pressing = plain("press click tap hit push select choose pick open go dabao daba dabaao dabaiye dabaen dabaye chuno chun kholo khol kholiye chalo दबाओ दबा दबाइए दबाएं दबाएँ क्लिक टैप चुनो चुनें खोलो खोल खोलें प्रेस")
    /// These name nothing in particular, and those too much for a passing word.
    private static let sweeping = plain("all everything selected item items these them here now yes sab sabhi सब सभी")
    private static let weighty = plain("account accounts permanently forever history data profile repository repo workspace project site page channel group database organization organisation team everyone")
    private static let linking = plain("ko par pe pr wala waala waali wali को पर पे वाला वाली")
    private static let pointing = plain("first second third fourth fifth last next it that this one these those pehla pehle pehli doosra dusra doosre dusre doosri dusri teesra tisra teesre aakhri akhri isko usko ise use yeh ye woh wo wala waala waali wali पहला पहले पहली दूसरा दूसरे दूसरी तीसरा तीसरे आखिरी इसको उसको इसे उसे यह ये वह वो वाला वाली")
    private static let throwing = plain("delete remove trash bin discard erase throw hatao hata hataen hatado mitao mita mitaen fenko phenko हटाओ हटा हटाएं हटाएँ मिटाओ मिटा मिटाएं डिलीट फेंको")
    private static let agreeing = plain("allow agree accept authorize authorise grant approve permit consent install enable join apply invite follow connect upload enroll enrol register verify trust activate revoke disable block report")
    private static let trusting = ["without asking", "without permission", "without confirmation", "don't ask", "dont ask", "no need to ask", "stop asking", "bina pooche", "bina puche", "bina poochhe", "mat poocho", "mat pucho", "mat puchho", "बिना पूछे", "मत पूछो"].map(Spelling.plain)
}
