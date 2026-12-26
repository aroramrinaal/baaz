// Whether a request was stopped, for work on another queue that has to know right before it acts.

import Foundation

final class Cancelled: @unchecked Sendable {
    private let lock = NSLock()
    private var stopped = false
    var now: Bool { lock.lock(); defer { lock.unlock() }; return stopped }
    func set() { lock.lock(); stopped = true; lock.unlock() }
}
