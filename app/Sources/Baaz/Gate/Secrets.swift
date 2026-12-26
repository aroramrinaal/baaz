// Takes out of labels and titles what looks like a secret or a person's number before anything leaves
// the Mac: long numbers, codes, keys and addresses. The words around them are all a risk check needs.

import Foundation

enum Secrets {
    static func masked(_ text: String) -> String {
        patterns.reduce(text) { text, pattern in
            pattern.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "•••")
        }
    }

    private static let patterns: [NSRegularExpression] = [
        #"[\w.+-]+@[\w-]+\.[\w.-]+"#,
        // Card, account and phone numbers and one-time codes, also in groups; not a price or a year.
        #"(?<![\p{Nd}.,₹$€£])(?:\p{Nd}[ -]?){5,}\p{Nd}"#,
        #"(?i)(?<=\b(?:otp|pin|code|cvv|password|passcode|ओटीपी|पासवर्ड)\b[^\p{Nd}\n]{1,12})\S*\p{Nd}\S*"#,
        // A key or token: long, and letters and digits mixed.
        #"(?=[\w-]*\p{Nd})(?=[\w-]*[A-Za-z])[\w-]{20,}"#,
    ].map { try! NSRegularExpression(pattern: $0) }
}
