// `Baaz ril`: feed the arguments to the parser one character at a time and print every step.
// The mode name is dropped; the rest of the command line is joined back into one RIL string.

import Foundation

enum RilCommand {
    static func run() {
        var reader = RilReader()
        let text = Arguments.all.dropFirst().joined(separator: " ")
        for (i, c) in text.enumerated() { for step in reader.feed(Substring(String(c))) { print(i + 1, step) } }
    }
}
