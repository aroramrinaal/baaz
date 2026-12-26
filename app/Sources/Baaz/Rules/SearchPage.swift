// The address of a search, so that "search for lofi on YouTube" is one step and not six.

import Foundation

enum SearchPage: String {
    case google, youtube, wikipedia, github, amazon, flipkart

    /// The site by the name people say.
    init?(_ words: [Word]) {
        guard let host = WebSites.find(words)?.host() else { return nil }
        self.init(host: host)
    }

    init?(host: String) {
        guard let found = Self.bases.first(where: { URL(string: $0.value)?.host() == host }) else { return nil }
        self = found.key
    }

    func url(for query: String) -> URL? {
        guard var parts = URLComponents(string: Self.bases[self]!), let name = parts.queryItems?.first?.name else { return nil }
        parts.queryItems = [URLQueryItem(name: name, value: query)]
        // A plus sign means a space to these sites.
        parts.percentEncodedQuery = parts.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return parts.url
    }

    /// What is searched for at such an address.
    static func query(of url: URL) -> String? {
        guard let host = url.host(), let page = SearchPage(host: host), let base = URLComponents(string: bases[page]!), url.path() == base.path else { return nil }
        return URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == base.queryItems?.first?.name }?.value
    }

    private static let bases: [SearchPage: String] = [
        .google: "https://www.google.com/search?q=", .youtube: "https://www.youtube.com/results?search_query=", .wikipedia: "https://www.wikipedia.org/w/index.php?search=",
        .github: "https://github.com/search?q=", .amazon: "https://www.amazon.in/s?k=", .flipkart: "https://www.flipkart.com/search?q=",
    ]
}
