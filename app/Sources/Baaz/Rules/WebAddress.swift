// Web addresses as people write them: with or without https, or "example dot com".
// File names look alike, so without https the ending must be a well-known one.

import Foundation

enum WebAddress {
    private static let endings: Set<String> = [
        "com", "org", "net", "in", "io", "ai", "dev", "co", "gov", "edu", "info", "me", "tv", "xyz", "uk", "us", "eu", "tech", "online", "site", "store", "news", "bharat",
    ]

    static func read(_ words: [Word], of text: String) -> URL? {
        let parts = words.map { String(text[$0.range]) }
        if parts.count == 1 { return url(parts[0]) }
        guard parts.count >= 3, parts.count % 2 == 1 else { return nil }
        for (place, word) in words.enumerated() where place % 2 == 1 { guard ["dot", "डॉट"].contains(word.plain) else { return nil } }
        return url(stride(from: 0, to: parts.count, by: 2).map { ["कॉम": "com", "इन": "in"][Spelling.plain(parts[$0])] ?? parts[$0] }.joined(separator: "."))
    }

    private static func url(_ text: String) -> URL? {
        // Letters that only look Latin could lead somewhere else.
        guard text.allSatisfy({ $0.isASCII && !$0.isWhitespace }) else { return nil }
        let written = text.lowercased()
        if written.hasPrefix("http://") || written.hasPrefix("https://") {
            guard let parts = URLComponents(string: text), parts.user == nil, parts.password == nil, let host = parts.host, host.contains(".") || host == "localhost" else { return nil }
            return parts.url
        }
        let isLocal = written.hasPrefix("localhost:")
        guard let parts = URLComponents(string: (isLocal ? "http://" : "https://") + text), parts.user == nil, parts.password == nil, let host = parts.host?.lowercased() else { return nil }
        if isLocal { return parts.port == nil ? nil : parts.url }
        let names = host.split(separator: ".", omittingEmptySubsequences: false)
        guard names.count >= 2, names.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" } }), endings.contains(String(names.last!)) else { return nil }
        return parts.url
    }
}
