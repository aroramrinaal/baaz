// One thing at a time, in the order it came. What waits behind a question waits; dropping the line throws
// away everything in it and cancels what is under way.

import Foundation

final class GateLine: @unchecked Sendable {
    typealias Job = @Sendable () async -> Void
    private let lock = NSLock()
    private var entrance: AsyncStream<Job>.Continuation?
    private var worker: Task<Void, Never>?

    func add(_ job: @escaping Job) {
        lock.lock(); defer { lock.unlock() }
        if entrance == nil { open() }
        entrance?.yield(job)
    }

    func drop() {
        lock.lock(); defer { lock.unlock() }
        entrance?.finish()
        worker?.cancel()
        entrance = nil
        worker = nil
    }

    private func open() {
        let (jobs, entrance) = AsyncStream<Job>.makeStream()
        self.entrance = entrance
        worker = Task.detached(priority: .userInitiated) {
            for await job in jobs {
                guard !Task.isCancelled else { return }
                await job()
            }
        }
    }
}
