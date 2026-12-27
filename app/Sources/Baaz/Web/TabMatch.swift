// Which tab is meant by a spoken name or a place in the row. Only when exactly one fits: with two of them, or with
// none, the model looks.

import Foundation

enum TabMatch {
    static func find(_ name: String, in titles: [String]) -> Int? {
        let words = Spelling.words(name)
        guard !words.isEmpty, !titles.isEmpty else { return nil }
        if words.count == 1, let place = places[words[0]] { return titles.indices.contains(place) ? place : nil }
        if words.count == 1, last.contains(words[0]) { return titles.count - 1 }
        let key = Spelling.key(name)
        // The whole words first; "news" is not "newsletter" as long as there is a tab with "news".
        let ways: [(String) -> Bool] = [
            { title in let own = Spelling.words(title); return words.allSatisfy(own.contains) },
            { title in let own = Spelling.words(title); return words.allSatisfy { word in own.contains { word.count > 3 && $0.hasPrefix(word) || $0 == word } } },
            { title in key.count > 3 && Spelling.key(title).contains(key) },  // "GitHub" and "git hub"
        ]
        for way in ways {
            let fitting = titles.indices.filter { way(titles[$0]) }
            if !fitting.isEmpty { return fitting.count == 1 ? fitting[0] : nil }
        }
        return nil
    }

    private static func numbered(_ rows: [String]) -> [String: Int] {
        Dictionary(uniqueKeysWithValues: rows.enumerated().flatMap { place, words in words.split(separator: " ").map { (Spelling.plain(String($0)), place) } })
    }
    private static let places = numbered(["first 1st pehla pehle pehli पहला पहले", "second 2nd doosra dusra doosre dusre दूसरा दूसरे", "third 3rd teesra tisra teesre तीसरा तीसरे", "fourth 4th chautha चौथा", "fifth 5th paanchva पाँचवाँ"])
    private static let last: Set<String> = Set("last aakhri akhri आखिरी".split(separator: " ").map { Spelling.plain(String($0)) })
}
