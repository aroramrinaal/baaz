// A recording in place of the microphone, given out as fast as it was spoken. For checks only.

import Foundation

final class RecordedSound: SoundSource, @unchecked Sendable {
    static let rate = 32_000.0  // bytes a second
    private let pcm: Data
    private let queue = DispatchQueue(label: "recording", qos: .userInteractive)
    private let lock = NSLock()
    private var timer: DispatchSourceTimer?

    init(_ pcm: Data) { self.pcm = pcm }

    var seconds: Double { Double(pcm.count) / Self.rate }

    func start(_ take: @escaping (Data) -> Void, trouble: @escaping (VoiceTrouble) -> Void) {
        let piece = 640  // 20 ms
        var at = 0
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: queue)
        timer.schedule(deadline: .now(), repeating: Double(piece) / Self.rate, leeway: .milliseconds(1))
        timer.setEventHandler { [self] in
            lock.lock(); defer { lock.unlock() }
            guard self.timer != nil, at < pcm.count else { return }
            take(pcm.subdata(in: at..<min(at + piece, pcm.count)))
            at += piece
        }
        lock.lock(); self.timer = timer; lock.unlock()
        timer.resume()
    }

    func stop() {
        lock.lock(); defer { lock.unlock() }
        timer?.cancel()
        timer = nil
    }
}
