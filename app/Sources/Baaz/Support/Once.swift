// An answer that several things may try to give, of which the first counts: the work itself, a timeout,
// or the request being cancelled. The one who waits is always answered, whatever becomes of the work.

import Foundation

final class Once<Answer>: @unchecked Sendable {
    private let lock = NSLock()
    private var answer: Answer?
    private var waiting: CheckedContinuation<Answer, Never>?

    func give(_ value: Answer) {
        lock.lock()
        guard answer == nil else { lock.unlock(); return }
        answer = value
        let waiting = waiting
        self.waiting = nil
        lock.unlock()
        waiting?.resume(returning: value)
    }

    /// The first answer, or `otherwise` when none comes in time or the request is cancelled. Only one may wait.
    func wait(atMost seconds: Double, otherwise: Answer) async -> Answer {
        // Strict, because macOS may let an ordinary timer run late by a tenth.
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: .global())
        timer.schedule(deadline: .now() + seconds, leeway: .milliseconds(10))
        timer.setEventHandler { self.give(otherwise) }
        timer.resume()
        defer { timer.cancel() }
        return await withTaskCancellationHandler {
            await withCheckedContinuation { hold($0) }
        } onCancel: { give(otherwise) }
    }

    private func hold(_ continuation: CheckedContinuation<Answer, Never>) {
        lock.lock()
        let answer = answer
        if answer == nil { waiting = continuation }
        lock.unlock()
        if let answer { continuation.resume(returning: answer) }
    }
}
