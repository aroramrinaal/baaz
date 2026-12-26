// The microphone, on only between start and stop. What it hears is handed on and never kept.
// An audio queue and not a capture session: measured on 27 Dec 2026 with an iPhone as the microphone, the
// first sound came after 0.14 to 0.28 s, against 2.2 s, and whatever is said before that is lost.
// Nothing here is done on the main thread. The audio queue is kept between holds, stopped.

import AudioToolbox
import CoreAudio
import Foundation

final class Microphone: SoundSource, @unchecked Sendable {
    /// 20 ms of sound in a piece, and enough pieces that a busy moment loses none.
    private static let pieceBytes: UInt32 = 640, pieces = 6

    private let queue = DispatchQueue(label: "microphone", qos: .userInteractive)
    private let lock = NSLock()
    private var take: ((Data) -> Void)?
    private var trouble: ((VoiceTrouble) -> Void)?
    /// Whether pieces go back into the audio queue once they are read.
    private var isRunning = false
    // Only used on `queue`.
    private var audio: AudioQueueRef?
    private var buffers: [AudioQueueBufferRef] = []
    private var device = AudioObjectID(kAudioObjectUnknown)
    private var onGone: AudioObjectPropertyListenerBlock?
    private var reopened = false

    deinit { dispose() }

    func start(_ take: @escaping (Data) -> Void, trouble: @escaping (VoiceTrouble) -> Void) {
        lock.lock(); self.take = take; self.trouble = trouble; lock.unlock()
        queue.async { [self] in
            reopened = false
            open()
        }
    }

    func stop() {
        lock.lock(); take = nil; trouble = nil; lock.unlock()
        // A new hold may have begun by the time this is done; then the microphone just stays on.
        queue.async { [self] in if !isWanted { rest() } }
    }

    private var isWanted: Bool { lock.lock(); defer { lock.unlock() }; return take != nil }
    private var runs: Bool {
        get { lock.lock(); defer { lock.unlock() }; return isRunning }
        set { lock.lock(); isRunning = newValue; lock.unlock() }
    }

    private func open() {
        guard isWanted else { return }
        guard let now = Self.usual() else { return tell(.noMicrophone) }
        if audio == nil || now != device {
            dispose()
            guard make() else { return tell(.noMicrophone) }
            device = now
            watch(now)
        }
        guard let audio, !runs else { return }
        runs = true
        for buffer in buffers { AudioQueueEnqueueBuffer(audio, buffer, 0, nil) }
        if AudioQueueStart(audio, nil) != noErr { again() }
        if !isWanted { rest() }
    }

    private func rest() {
        guard let audio, runs else { return }
        runs = false
        AudioQueueStop(audio, true)
    }

    /// macOS turns whatever the device gives into the 16 kHz mono that is sent on.
    private func make() -> Bool {
        var format = AudioStreamBasicDescription(
            mSampleRate: 16_000, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
            mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0
        )
        var made: AudioQueueRef?
        let answer = AudioQueueNewInput(&format, { me, audio, buffer, _, _, _ in
            guard let me else { return }
            Unmanaged<Microphone>.fromOpaque(me).takeUnretainedValue().heard(buffer, of: audio)
        }, Unmanaged.passUnretained(self).toOpaque(), nil, nil, 0, &made)
        guard answer == noErr, let made else { return false }
        audio = made
        for _ in 0..<Self.pieces {
            var buffer: AudioQueueBufferRef?
            if AudioQueueAllocateBuffer(made, Self.pieceBytes, &buffer) == noErr, let buffer { buffers.append(buffer) }
        }
        return !buffers.isEmpty
    }

    private func heard(_ buffer: AudioQueueBufferRef, of audio: AudioQueueRef) {
        // Given under the lock, so that nothing comes after stop.
        lock.lock(); defer { lock.unlock() }
        guard isRunning else { return }
        if let pcm = Self.pcm(of: buffer.pointee) { take?(pcm) }
        AudioQueueEnqueueBuffer(audio, buffer, 0, nil)
    }

    static func pcm(of buffer: AudioQueueBuffer) -> Data? {
        buffer.mAudioDataByteSize > 0 ? Data(bytes: buffer.mAudioData, count: Int(buffer.mAudioDataByteSize)) : nil
    }

    private func dispose() {
        if let onGone, device != kAudioObjectUnknown { AudioObjectRemovePropertyListenerBlock(device, &Self.isAlive, queue, onGone) }
        onGone = nil
        device = AudioObjectID(kAudioObjectUnknown)
        runs = false
        if let audio { AudioQueueDispose(audio, true) }  // and its buffers with it
        audio = nil
        buffers = []
    }

    // MARK: - Which one it is, and whether it is still there

    nonisolated(unsafe) private static var isAlive = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyDeviceIsAlive, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)

    /// The microphone chosen in System Settings.
    private static func usual() -> AudioObjectID? {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultInputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var device = AudioObjectID(kAudioObjectUnknown), size = UInt32(MemoryLayout<AudioObjectID>.size)
        let answer = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device)
        return answer == noErr && device != kAudioObjectUnknown ? device : nil
    }

    /// Headphones that go away in the middle of a hold: go on with what macOS picks instead.
    private func watch(_ device: AudioObjectID) {
        let gone: AudioObjectPropertyListenerBlock = { [weak self] _, _ in self?.again() }
        AudioObjectAddPropertyListenerBlock(device, &Self.isAlive, queue, gone)
        onGone = gone
    }

    /// Once per hold, or a microphone that cannot work would be opened for ever.
    private func again() {
        dispose()
        guard isWanted else { return }
        if reopened { return tell(.microphoneLost) }
        reopened = true
        open()
    }

    private func tell(_ what: VoiceTrouble) {
        lock.lock(); let trouble = trouble; lock.unlock()
        trouble?(what)
    }
}
