// Finds an app by what people call it. A name must fit one app exactly: its own name, a common spoken
// form, or its name without the maker ("Word" for Microsoft Word). Two apps that fit are no match.

import Foundation

struct AppIndex {
    static let empty = AppIndex([])

    let apps: [MacApp]
    var isEmpty: Bool { apps.isEmpty }
    private var own: [String: Set<Int>] = [:]
    private var spoken: [String: Set<Int>] = [:]
    private var short: [String: Set<Int>] = [:]

    /// `names` are all the names the system has for an app, in any language.
    init(_ found: [(app: MacApp, names: [String])]) {
        apps = found.map(\.app)
        for (place, item) in found.enumerated() {
            for name in item.names + [item.app.name] {
                Self.add(name, place, to: &own)
                if let shorter = Self.withoutMaker(name) { Self.add(shorter, place, to: &short) }
            }
            for name in SpokenNames.of(item.app.id) { Self.add(name, place, to: &spoken) }
        }
    }

    /// `sure` is for "open": other verbs may mean something else than the app with a name like "Music".
    func find(_ name: String, sure: Bool = true) -> MacApp? {
        var key = Spelling.key(name)
        if key.hasSuffix("app"), Spelling.plain(name).hasSuffix(".app") { key.removeLast(3) }
        guard !key.isEmpty, !SpokenNames.vague.contains(key) else { return nil }
        if !sure, SpokenNames.everyday.contains(key) { return nil }
        for level in [own, spoken, short] {
            if let places = level[key] { return places.count == 1 ? apps[places.first!] : nil }
        }
        return nil
    }

    private static func add(_ name: String, _ place: Int, to list: inout [String: Set<Int>]) {
        let key = Spelling.key(name)
        if !key.isEmpty { list[key, default: []].insert(place) }
    }

    private static let makers: Set<String> = ["google", "microsoft", "adobe", "apple", "mozilla", "brave"]

    /// "Adobe Photoshop 2026" is Photoshop to everyone.
    private static func withoutMaker(_ name: String) -> String? {
        var words = Spelling.words(name)
        if words.count > 1, let year = Int(words.last!), (2000...2100).contains(year) { words.removeLast() }
        guard words.count > 1, makers.contains(words[0]) else { return nil }
        return words.dropFirst().joined(separator: " ")
    }
}
