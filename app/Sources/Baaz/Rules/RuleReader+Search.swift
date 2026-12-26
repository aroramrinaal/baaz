// "Search for lofi on YouTube", "YouTube par lofi search karo", "Chrome kholo aur Delhi weather search karo".
// Without a site or browser it may be about the app in front, so then it counts only right after one was opened.

import Foundation

extension RuleReader {
    func searching(_ phrase: Phrase, of text: String) -> Command? {
        guard let (about, first) = searched(phrase.words, done: phrase.endsDone) else { return nil }
        let (page, browser, rest) = place(in: about, first: first)
        var words = rest
        if first, words.first?.plain == "for" { words.removeFirst() }
        if !first, let last = words.last, ["ko", "को"].contains(last.plain) { words.removeLast() }
        guard let from = words.first, let to = words.last, words.count <= 10, Joint.all(in: words).isEmpty,
              !words.contains(where: { !$0.quoted && (Lexicon.negating.contains($0.plain) || Self.vague.contains($0.plain)) }) else { return nil }
        if page == nil, let url = WebAddress.read(words, of: text) { return browser.map { .visit(url, browser: $0) } ?? .search(url.absoluteString) }
        let query = String(text[from.range.lowerBound..<to.range.upperBound])
        guard page != nil || browser != nil else { return .search(query) }
        return (page ?? .google).url(for: query).map { .visit($0, browser: browser) }
    }

    /// The word itself off, at either end.
    private func searched(_ words: [Word], done: Bool) -> (about: [Word], first: Bool)? {
        var words = words, done = done
        // "Search kar do": the helping verbs are only folded into words the rules know.
        while words.count > 1, let last = words.last, !last.quoted, Lexicon.doing.contains(last.plain) || Lexicon.giving.contains(last.plain) { words.removeLast(); done = true }
        guard words.count > 1 else { return nil }
        if Self.verbs.contains(words[0].plain), !words[0].quoted { return (Array(words.dropFirst()), true) }
        if words[0].plain == "google", !words[0].quoted, !done, app(words, sure: true) == nil, WebSites.find(words) == nil, words[1].idea != .particle, !Self.verbs.contains(words[1].plain) { return (Array(words.dropFirst()), true) }
        if done, let last = words.last, !last.quoted, Self.verbs.contains(last.plain) { return (Array(words.dropLast()), false) }
        return nil
    }

    /// "… on YouTube", "YouTube par …", "search YouTube for …", and the same with a browser.
    private func place(in words: [Word], first: Bool) -> (SearchPage?, MacApp?, [Word]) {
        func known(_ words: [Word]) -> (SearchPage?, MacApp?)? {
            if let browser = app(words, sure: true), AppHabits.isBrowser(browser.id) { return (nil, browser) }
            return SearchPage(words).map { ($0, nil) }
        }
        for length in [1, 2] where words.count > length + 1 {
            let head = Array(words.prefix(length)), tail = Array(words.suffix(length))
            if first, ["on", "in"].contains(words[words.count - length - 1].plain), let (page, browser) = known(tail) { return (page, browser, Array(words.dropLast(length + 1))) }
            let tie = words[length].plain
            if first ? tie == "for" : ["par", "pe", "mein", "me", "पर", "पे", "में"].contains(tie), let (page, browser) = known(head) { return (page, browser, Array(words.dropFirst(length + 1))) }
            // "Lofi YouTube par search karo"
            if !first, words.count > length + 1, ["par", "pe", "mein", "me", "पर", "पे", "में"].contains(words.last!.plain), let (page, browser) = known(Array(words.dropLast().suffix(length))) {
                return (page, browser, Array(words.dropLast(length + 1)))
            }
        }
        return (nil, nil, words)
    }

    /// A search without a place belongs to the browser or site opened just before it; nil when there is none.
    func placed(_ parts: [Reading.Part]) -> [Reading.Part]? {
        var all: [Reading.Part] = []
        for part in parts {
            guard case .search(let query) = part.command else { all.append(part); continue }
            var url = URL(string: query), browser: MacApp?
            if url?.scheme != "https" { url = nil }
            switch all.last?.command {
            case .open(let app) where AppHabits.isBrowser(app.id):
                browser = app
                url = url ?? SearchPage.google.url(for: query)
            case .visit(let site, let app) where SearchPage.query(of: site) == nil:
                guard let page = site.host().flatMap(SearchPage.init(host:)) else { return nil }
                browser = app
                url = page.url(for: query)
            default: return nil
            }
            guard let url else { return nil }
            all.append(Reading.Part(command: .visit(url, browser: browser), start: part.start))
        }
        return all
    }

    private static let verbs: Set<String> = Set(["search", "सर्च"].map(Spelling.plain))
    /// "Search it" and "search this page" are about the screen.
    private static let vague: Set<String> = Set("it this that these here page isko ise yeh ye yahan isme इसको इसे यह यहाँ".split(separator: " ").map { Spelling.plain(String($0)) })
}
