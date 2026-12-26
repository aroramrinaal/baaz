// A request the rules understood from its first word to its last, as commands in the order they were asked.

import Foundation

struct Reading {
    struct Part {
        let command: Command
        /// Where this part begins in the request, so that what is left of it can be handed to the model.
        let start: String.Index
    }

    let request: String
    let parts: [Part]
    let tongue: Tongue

    var isStop: Bool { parts.count == 1 && parts[0].command == .stop }

    func rest(from part: Int) -> String {
        part == 0 ? request : String(request[parts[part].start...]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
