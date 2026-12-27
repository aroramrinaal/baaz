// Which number each control has. A control keeps its number for as long as Baaz runs, and no other one gets it,
// since the model goes on using the numbers it has read before: with new ones on every screen, the #29 that
// was a file a moment ago was another file, and that one was opened.

import Foundation

final class Numbering: @unchecked Sendable {
    static let shared = Numbering()
    /// Short numbers are easier to repeat; the brain takes three digits.
    private static let most = 940

    private let lock = NSLock()
    private var known: [String: Int] = [:], last = 0

    /// In their order. Things of one name are told apart by which of them it is.
    func numbers(for controls: [Control], in pid: pid_t) -> [Int] {
        lock.lock(); defer { lock.unlock() }
        if last + controls.count > Self.most { (known, last) = ([:], 0) }
        var often: [String: Int] = [:]
        return controls.map { control in
            let name = "\(control.owner ?? pid)|\(control.role)|\(control.title)|\(control.layer)"
            often[name, default: 0] += 1
            let key = "\(name)|\(often[name]!)"
            if let number = known[key] { return number }
            last += 1
            known[key] = last
            return last
        }
    }
}
