// How loud a voice is, for the wing in the bar, and whether there was one at all. Speech recognition may
// make up a word when it is given silence, so a hold in which nothing was loud enough is never sent on.

import Foundation

final class Loudness: @unchecked Sendable {
    /// In dB under the loudest there is. A quiet voice at a laptop is around -40, a quiet room under -55.
    private static let quiet = -50.0, loud = -16.0
    /// Seconds of sound that make a voice, and not the click of the key.
    private static let enough = 0.06

    private let lock = NSLock()
    private var voiced = 0.0, now = 0.0

    var heardVoice: Bool { lock.lock(); defer { lock.unlock() }; return voiced >= Self.enough }
    /// From 0 to 1. It rises at once and falls slowly.
    var level: Double { lock.lock(); defer { lock.unlock() }; return now }

    func take(_ pcm: Data) {
        let count = pcm.count / 2
        guard count > 0 else { return }
        let power = pcm.withUnsafeBytes { bytes in
            (0..<count).reduce(0.0) { sum, k in
                let sample = Double(Int16(littleEndian: bytes.loadUnaligned(fromByteOffset: k * 2, as: Int16.self)))
                return sum + sample * sample
            }
        }
        let decibels = 10 * log10(max(1, power / Double(count)) / (32768 * 32768))
        let seconds = Double(count) / 16_000
        lock.lock(); defer { lock.unlock() }
        if decibels > Self.quiet { voiced += seconds }
        let height = max(0, min(1, (decibels - Self.quiet) / (Self.loud - Self.quiet)))
        now = max(height, now * exp(-seconds / 0.12))
    }
}
