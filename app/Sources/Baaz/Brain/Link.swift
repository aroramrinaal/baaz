// A WebSocket to the brain: screenshots, sound and JSON up, JSON down.
// The message formats are described in brain/baaz_brain/api/live.py and, for sound, speech.py.
// A screenshot is 4 bytes (the header's length, little endian), the header as JSON, then the JPEG.

import Foundation

final class Link: NSObject, URLSessionWebSocketDelegate {
    var onMessage: (([String: Any]) -> Void)?
    var onClosed: (() -> Void)?

    private var task: URLSessionWebSocketTask?
    private var session: URLSession?
    private let lock = NSLock()
    private var leaving = 0
    private var closed = false

    init(url: URL, token: String) {
        super.init()
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 5
        let session = URLSession(configuration: .ephemeral, delegate: self, delegateQueue: nil)
        self.session = session
        task = session.webSocketTask(with: request)
    }

    func open() {
        task?.resume()
        receive()
    }

    var waiting: Int {
        lock.lock(); defer { lock.unlock() }
        return leaving
    }

    func send(_ message: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: message), let text = String(data: data, encoding: .utf8) else { return }
        task?.send(.string(text)) { [weak self] error in if error != nil { self?.end() } }
    }

    /// What is sent before the socket is open goes out, in order, once it is.
    func send(sound pcm: Data) {
        task?.send(.data(pcm)) { [weak self] error in if error != nil { self?.end() } }
    }

    func send(frame header: [String: Any], jpeg: Data) {
        guard let head = try? JSONSerialization.data(withJSONObject: header) else { return }
        var size = UInt32(head.count).littleEndian
        var data = Data(bytes: &size, count: 4)
        data.append(head)
        data.append(jpeg)
        lock.lock(); leaving += 1; lock.unlock()
        task?.send(.data(data)) { [weak self] error in
            guard let self else { return }
            self.lock.lock(); self.leaving -= 1; self.lock.unlock()
            if error != nil { self.end() }
        }
    }

    func close() {
        lock.lock(); let was = closed; closed = true; lock.unlock()
        if was { return }
        task?.cancel(with: .goingAway, reason: nil)
        session?.invalidateAndCancel()
    }

    private func receive() {
        task?.receive { [weak self] result in
            guard let self else { return }
            switch result {
            case .failure: self.end()
            case .success(let message):
                if case .string(let text) = message, let object = (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any] {
                    self.onMessage?(object)
                }
                self.receive()
            }
        }
    }

    private func end() {
        lock.lock(); let was = closed; closed = true; lock.unlock()
        if was { return }
        session?.invalidateAndCancel()
        onClosed?()
    }

    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith code: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        end()
    }
}
