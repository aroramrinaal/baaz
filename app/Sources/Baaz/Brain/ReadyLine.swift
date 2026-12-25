// Reads the port the brain prints on its first line of output, and gives up after 20 seconds.
// Whichever comes first, a line, a closed pipe or the timeout, answers the wait once.

import Foundation

final class ReadyLine: @unchecked Sendable {
    static func port(from handle: FileHandle) async throws -> Int {
        try await withCheckedThrowingContinuation { continuation in
            let line = ReadyLine { result in
                handle.readabilityHandler = nil
                continuation.resume(with: result)
            }
            handle.readabilityHandler = { line.take($0.availableData) }
            DispatchQueue.global().asyncAfter(deadline: .now() + 20) {
                line.answer(.failure(Brain.Problem(description: "The brain took too long to start")))
            }
        }
    }

    private let lock = NSLock()
    private var buffer = Data(), answered = false
    private let done: (Result<Int, Error>) -> Void
    init(done: @escaping (Result<Int, Error>) -> Void) { self.done = done }

    func take(_ data: Data) {
        if data.isEmpty {
            answer(.failure(Brain.Problem(description: "The brain stopped before it was ready. Run it by hand to see why.")))
            return
        }
        lock.lock()
        buffer.append(data)
        let line = buffer.firstIndex(of: 10).map { buffer[..<$0] }
        lock.unlock()
        guard let line else { return }
        if let ready = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any], let port = ready["port"] as? Int {
            answer(.success(port))
        } else {
            answer(.failure(Brain.Problem(description: "The brain did not say which port it uses")))
        }
    }

    func answer(_ result: Result<Int, Error>) {
        lock.lock()
        let first = !answered
        answered = true
        lock.unlock()
        if first { done(result) }
    }
}
