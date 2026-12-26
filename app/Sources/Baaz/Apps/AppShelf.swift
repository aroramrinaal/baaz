// Keeps the app index at hand. It is read again in the background when it is a minute old, so asking
// never waits for the disk and a new app is known by the next request.

import Foundation

final class AppShelf: @unchecked Sendable {
    static let shared = AppShelf()
    private let lock = NSLock()
    private var held = AppIndex.empty
    private var read: Date?
    private var reading = false

    var index: AppIndex {
        refresh()
        lock.lock(); defer { lock.unlock() }
        return held
    }

    /// Just after the start it may still be reading.
    func ready() async -> AppIndex {
        for _ in 0..<60 where index.isEmpty && !Task.isCancelled { try? await Task.sleep(for: .milliseconds(50)) }
        return index
    }

    func refresh() {
        lock.lock(); defer { lock.unlock() }
        guard !reading, read.map({ Date.now.timeIntervalSince($0) > 60 }) ?? true else { return }
        reading = true
        DispatchQueue.global(qos: .userInitiated).async {
            let index = AppScan.run()
            self.lock.lock()
            self.held = index
            self.read = .now
            self.reading = false
            self.lock.unlock()
        }
    }
}
