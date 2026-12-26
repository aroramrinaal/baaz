// Pages whose one big field only searches. Google's search box says it takes many lines, as a chat does,
// and Baaz used to ask before every search. Whole hosts, so that Google's mail and chat are not among them.

import Foundation

enum SearchSites {
    static func has(_ host: String) -> Bool {
        let host = host.lowercased().replacing(#/^www\./#, with: "")
        return hosts.contains(host) || host.wholeMatch(of: #/google\.(com?\.)?[a-z]{2,3}/#) != nil
    }

    /// The field says itself that it searches.
    static func soundsLikeOne(_ label: String) -> Bool { !words.isDisjoint(with: Spelling.words(label)) }

    private static let hosts: Set<String> = ["new-tab-page", "bing.com", "duckduckgo.com", "search.brave.com", "ecosia.org"]
    private static let words = Set("search khojo khojen खोजें खोजो खोज सर्च".split(separator: " ").map { Spelling.plain(String($0)) })
}
