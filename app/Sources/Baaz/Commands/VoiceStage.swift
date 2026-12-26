// A made-up microphone and ear for the voice drill, and a model around them that carries nothing out.

import Foundation

final class MadeUpMicrophone: SoundSource, @unchecked Sendable {
    private let lock = NSLock()
    private var take: ((Data) -> Void)?, trouble: ((VoiceTrouble) -> Void)?
    private(set) var starts = 0
    var isOn: Bool { lock.lock(); defer { lock.unlock() }; return take != nil }
    /// Trouble it has as soon as it is opened.
    var broken: VoiceTrouble?

    func start(_ take: @escaping (Data) -> Void, trouble: @escaping (VoiceTrouble) -> Void) {
        lock.lock(); self.take = take; self.trouble = trouble; starts += 1; lock.unlock()
        if let broken { trouble(broken) }
    }

    func stop() { lock.lock(); take = nil; trouble = nil; lock.unlock() }

    /// 20 ms of a hum, or of silence.
    func sound(loud: Bool = true, times: Int = 10) {
        lock.lock(); let take = take; lock.unlock()
        for _ in 0..<times { take?(Self.piece(loud ? 6000 : 4)) }
    }

    func fail(_ what: VoiceTrouble) { lock.lock(); let trouble = trouble; lock.unlock(); trouble?(what) }

    static func piece(_ height: Double) -> Data {
        var pcm = Data()
        for k in 0..<320 { withUnsafeBytes(of: Int16(height * sin(Double(k) * 0.09)).littleEndian) { pcm.append(contentsOf: $0) } }
        return pcm
    }
}

final class MadeUpEar: Hearing {
    var onEvent: ((HearingEvent) -> Void)?
    private(set) var heard = 0, isOpen = false, isReleased = false, isClosed = false
    func hear(_ pcm: Data) { heard += pcm.count }
    func open() { isOpen = true }
    func release() { isReleased = true }
    func close() { isClosed = true }
}

@MainActor final class VoiceStage {
    static let patience = Voice.Patience(tap: 0.05, firstSound: 0.2, words: 0.2, longest: 0.4, note: 0.12)
    let microphone = MadeUpMicrophone()
    private(set) var ears: [MadeUpEar] = []
    private(set) var asked: [String] = []
    private(set) var taps = 0
    private(set) var model: Model!
    var ear: MadeUpEar { ears.last ?? MadeUpEar() }
    var voice: Voice { model.voice }

    init(allowed: Bool = true) {
        let voice = Voice(source: microphone, ear: { [unowned self] in
            let ear = MadeUpEar()
            ears.append(ear)
            return ear
        }, patience: Self.patience)
        voice.isAllowed = { allowed }
        model = Model(voice: voice)
        model.instead = { [unowned self] in asked.append($0) }
        voice.onTap = { [unowned self] in taps += 1 }
    }

    func wait(_ seconds: Double = 0.02) async { try? await Task.sleep(for: .seconds(seconds)) }

    /// Press and talk, long enough not to be a tap.
    func hold(loud: Bool = true) async {
        voice.press()
        microphone.sound(loud: loud)
        await wait(0.08)
    }

    func hear(_ event: HearingEvent) async {
        ear.onEvent?(event)
        await wait()
    }

    /// A whole hold with these final words.
    func say(_ words: String) async {
        await hold()
        voice.release()
        await hear(.final(words))
    }
}
