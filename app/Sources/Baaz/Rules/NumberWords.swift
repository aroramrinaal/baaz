// Numbers from 0 to 100, as digits and as words: with "translit" Saaras writes "pachaas" and "fifty", not 50.
// In Hindi only the round ones and the quarters, which is what people ask a volume to be.

import Foundation

enum NumberWords {
    static func read(_ word: String) -> Int? {
        let digits = word.hasSuffix("%") ? String(word.dropLast()) : word
        if let number = Int(digits), !digits.isEmpty { return (0...100).contains(number) ? number : nil }
        return words[word]
    }

    private static let words: [String: Int] = {
        var all: [String: Int] = [:]
        for (number, names) in table { for name in names.split(separator: " ") { all[Spelling.plain(String(name))] = number } }
        return all
    }()

    private static let table: [(Int, String)] = [
        (0, "zero शून्य ज़ीरो"), (1, "one"), (2, "two"), (3, "three"), (4, "four"), (5, "five paanch panch पाँच"), (6, "six"), (7, "seven"), (8, "eight"), (9, "nine"),
        (10, "ten das dus दस"), (15, "fifteen pandrah pandra पंद्रह"), (20, "twenty bees bis बीस"), (25, "pachees pachchees pachis पच्चीस"),
        (30, "thirty tees tis तीस"), (40, "forty fourty chaalees chalees chaalis chalis चालीस"), (50, "fifty half pachaas pachas pachaash aadha aadhi पचास आधा आधी"),
        (60, "sixty saath sath साठ"), (70, "seventy sattar सत्तर"), (75, "pachattar pachhattar पचहत्तर"), (80, "eighty assi अस्सी"), (90, "ninety nabbe nabe नब्बे"),
        (100, "hundred sau सौ"),
    ]
}
