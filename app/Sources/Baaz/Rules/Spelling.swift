// One plain spelling for text that can be written many ways: case, nukta, chandrabindu, curly quotes
// and invisible marks go. खोलो stays खोलो and ज़रा becomes जरा; no word is translated here.

import Foundation

enum Spelling {
    static func plain(_ text: String) -> String {
        // Taken apart first, because the nukta may be a mark of its own or part of the letter.
        let apart = text.lowercased().decomposedStringWithCanonicalMapping
        var kept = String.UnicodeScalarView()
        for scalar in apart.unicodeScalars {
            switch scalar.value {
            case 0x093C: continue
            case 0x0901: kept.append("\u{0902}")
            case 0x2018, 0x2019, 0x02BC: kept.append("'")
            default: if scalar.properties.generalCategory != .format { kept.append(scalar) }
            }
        }
        return String(kept).precomposedStringWithCanonicalMapping
    }

    /// Letters and digits only, so that "Whats App", "WhatsApp" and "whats-app" are one name.
    static func key(_ text: String) -> String {
        String(String.UnicodeScalarView(plain(text).unicodeScalars.filter {
            let kind = $0.properties.generalCategory
            return $0.properties.isAlphabetic || kind == .decimalNumber || kind == .nonspacingMark || kind == .spacingMark
        }))
    }

    /// The words of a label, plainly spelled and without punctuation.
    static func words(_ text: String) -> [String] {
        plain(text).split { $0.isWhitespace || $0.isPunctuation || $0.isSymbol }.map(String.init)
    }

    static func isDevanagari(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x0900...0x097F).contains($0.value) }
    }
}
