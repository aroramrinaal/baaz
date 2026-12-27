// replace!#3,"old words","new words" and select!#3,"words": finds words in a text by themselves and selects
// exactly those, where dragging or counting arrow keys goes wrong. What the text holds stays on this Mac.

import ApplicationServices
import Foundation

enum TextPart {
    /// Nil when just these words are selected now, otherwise why not. Only on Reach's queue.
    static func select(_ words: String, in field: AXUIElement) -> String? {
        let words = words.replacing(#/ ?⏎ ?/#) { _ in "\n" }
        guard !words.isEmpty else { return "name the words that are there now" }
        guard let text = AXRead.value(field, "AXValue") as? String else { return "the text there cannot be read; use the keyboard" }
        let whole = text as NSString
        var found = ranges(of: words, in: whole, [])
        if found.isEmpty { found = ranges(of: words, in: whole, [.caseInsensitive, .diacriticInsensitive]) }
        guard let first = found.first else { return "the words “\(words.prefix(60))” are not in that text; copy them exactly as they stand there" }
        guard found.count == 1 else { return "these words are there \(found.count) times; give more of the words around the one you mean" }
        var range = CFRange(location: first.location, length: first.length)
        guard let value = AXValueCreate(.cfRange, &range) else { return "it cannot be selected" }
        if AXRead.value(field, "AXFocused") as? Bool != true { AXUIElementSetAttributeValue(field, "AXFocused" as CFString, kCFBooleanTrue) }
        guard AXUIElementSetAttributeValue(field, "AXSelectedTextRange" as CFString, value) == .success else { return "that text does not let words be selected this way; use the keyboard" }
        for _ in 0..<8 {
            if (AXRead.value(field, "AXSelectedText") as? String) == whole.substring(with: first), AXRead.value(field, "AXFocused") as? Bool == true { return nil }
            usleep(30_000)
        }
        return "the words could not be selected; use the keyboard"
    }

    private static func ranges(of words: String, in text: NSString, _ options: NSString.CompareOptions) -> [NSRange] {
        var all: [NSRange] = [], from = 0
        while from < text.length, all.count < 50 {
            let next = text.range(of: words, options: options, range: NSRange(location: from, length: text.length - from))
            guard next.location != NSNotFound else { break }
            all.append(next)
            from = next.location + max(1, next.length)
        }
        return all
    }
}
