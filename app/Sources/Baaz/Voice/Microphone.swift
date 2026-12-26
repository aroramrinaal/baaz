// The microphone, on only between start and stop. What it hears is handed on and never kept.
// Nothing here is done on the main thread, because opening a microphone may take a few tenths of a second.
// The session is kept between holds, stopped, so that the next one starts sooner.

import AVFoundation

final class Microphone: NSObject, SoundSource, AVCaptureAudioDataOutputSampleBufferDelegate, @unchecked Sendable {
    private let queue = DispatchQueue(label: "microphone", qos: .userInteractive)
    private let sounds = DispatchQueue(label: "microphone.sound", qos: .userInteractive)
    private let lock = NSLock()
    private var take: ((Data) -> Void)?
    private var trouble: ((VoiceTrouble) -> Void)?
    // Only used on `queue`.
    private var session: AVCaptureSession?
    private var device: AVCaptureDevice?
    private var reopened = false

    override init() {
        super.init()
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(unplugged), name: AVCaptureDevice.wasDisconnectedNotification, object: nil)
        center.addObserver(self, selector: #selector(failed), name: AVCaptureSession.runtimeErrorNotification, object: nil)
    }

    func start(_ take: @escaping (Data) -> Void, trouble: @escaping (VoiceTrouble) -> Void) {
        lock.lock(); self.take = take; self.trouble = trouble; lock.unlock()
        queue.async { [self] in
            reopened = false
            open()
        }
    }

    func stop() {
        lock.lock(); take = nil; trouble = nil; lock.unlock()
        queue.async { [self] in if !isWanted { session?.stopRunning() } }
    }

    private var isWanted: Bool { lock.lock(); defer { lock.unlock() }; return take != nil }

    private func open() {
        guard isWanted else { return }
        guard let now = AVCaptureDevice.default(for: .audio) else { return tell(.noMicrophone) }
        if session == nil || device?.uniqueID != now.uniqueID || device?.isConnected != true {
            session?.stopRunning()
            session = make(with: now)
            device = now
        }
        guard let session else { return tell(.noMicrophone) }
        if !session.isRunning { session.startRunning() }
        if !isWanted { session.stopRunning() }
    }

    private func make(with device: AVCaptureDevice) -> AVCaptureSession? {
        let session = AVCaptureSession(), output = AVCaptureAudioDataOutput()
        guard let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input), session.canAddOutput(output) else { return nil }
        output.audioSettings = [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16_000, AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false,
        ]
        output.setSampleBufferDelegate(self, queue: sounds)
        session.addInput(input)
        session.addOutput(output)
        return session
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput buffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pcm = Self.pcm(of: buffer) else { return }
        // Given under the lock, so that nothing comes after stop.
        lock.lock(); defer { lock.unlock() }
        take?(pcm)
    }

    static func pcm(of buffer: CMSampleBuffer) -> Data? {
        guard let block = CMSampleBufferGetDataBuffer(buffer) else { return nil }
        var pcm = Data(count: CMBlockBufferGetDataLength(block))
        let count = pcm.count
        guard count > 0 else { return nil }
        let status = pcm.withUnsafeMutableBytes { CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: count, destination: $0.baseAddress!) }
        return status == kCMBlockBufferNoErr ? pcm : nil
    }

    /// Headphones that go away in the middle of a hold: go on with what macOS picks instead.
    @objc private func unplugged(_ note: Notification) {
        let gone = (note.object as? AVCaptureDevice)?.uniqueID
        queue.async { [self] in if gone == device?.uniqueID { again() } }
    }

    @objc private func failed(_ note: Notification) {
        let from = note.object as? AVCaptureSession
        queue.async { [self] in if from === session { again() } }
    }

    /// Once per hold, or a microphone that cannot work would be opened for ever.
    private func again() {
        session?.stopRunning()
        session = nil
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
