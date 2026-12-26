// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// Whether an action ends the request (done, fail or answer), and what it says to the user.
// Any other action gives nil, and the work goes on.

import Foundation

extension Model {
    static func ending(_ ril: String) -> (text: String, failed: Bool)? {
        var reader = RilReader(), last: Step?
        for step in reader.feed(Substring(ril)) { last = step }
        guard case .event(let name, let arguments, _)? = last, ["done", "fail", "answer"].contains(name) else { return nil }
        let text = (arguments.first ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return (text.isEmpty && name == "fail" ? "Could not do it" : text, name == "fail")
    }
}
