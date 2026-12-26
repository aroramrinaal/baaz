// One hold's connection to the brain's /v1/listen: sound up, words down.
// Messages are described in brain/baaz_brain/api/speech.py.

import Foundation

final class Ear: Hearing, @unchecked Sendable {
    var onEvent: ((HearingEvent) -> Void)?
    private let lock = NSLock()
    private var link: Link?
    private var kept = Data()
    private var released = false, over = false

    /// Measured on 26 Dec 2026: "translit" with "auto" gave clean words in the letters people type Hinglish
    /// in, live and final alike. App names as key terms changed nothing, except that silence came back as
    /// the whole list, so there are none.
    private static let manner = [URLQueryItem(name: "turns", value: "manual"), URLQueryItem(name: "language", value: "auto"), URLQueryItem(name: "mode", value: "translit")]

    func open() {
        Task.detached { [self] in
            do { connect(to: try await Brain.shared.find()) } catch {
                tell(.trouble(.brain(Permission.key.isGranted ? "\(error)" : Trouble.permission(.key).text)), last: true)
            }
        }
    }

    func hear(_ pcm: Data) {
        lock.lock(); defer { lock.unlock() }
        guard !released, !over else { return }
        if let link { link.send(sound: pcm) } else { kept.append(pcm) }
    }

    func release() {
        lock.lock(); defer { lock.unlock() }
        guard !released else { return }
        released = true
        link?.send(["type": "release"])
    }

    func close() {
        lock.lock()
        over = true
        kept = Data()
        let link = link
        self.link = nil
        lock.unlock()
        link?.close()
    }

    private func connect(to brain: Brain.Endpoint) {
        let link = Link(url: brain.socket(of: "listen").appending(queryItems: Self.manner), token: brain.token)
        link.onMessage = { [weak self] in self?.take($0) }
        link.onClosed = { [weak self] in self?.tell(.trouble(.dropped), last: true) }
        // All under the lock, so that what was kept goes up before what is being said now.
        lock.lock(); defer { lock.unlock() }
        guard !over else { return }
        self.link = link
        link.open()
        if !kept.isEmpty { link.send(sound: kept) }
        kept = Data()
        if released { link.send(["type": "release"]) }
    }

    private func take(_ message: [String: Any]) {
        let text = message["text"] as? String ?? ""
        switch message["type"] as? String {
        case "partial": tell(.words(text))
        case "final": tell(.final(text), last: true)
        case "error" where message["fatal"] as? Bool == true:
            Diary.note("voice: \(message["code"] as? String ?? "error") \(message["upstream_status"] as? Int ?? 0)")
            tell(.trouble(VoiceTrouble(code: message["code"] as? String ?? "", status: message["upstream_status"] as? Int)), last: true)
        default: break
        }
    }

    private func tell(_ event: HearingEvent, last: Bool = false) {
        lock.lock(); let was = over; if last { over = true }; lock.unlock()
        if !was { onEvent?(event) }
    }
}
