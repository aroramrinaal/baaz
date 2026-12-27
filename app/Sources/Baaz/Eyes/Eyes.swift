// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// The newest picture of the main display, without Baaz's own windows, as a JPEG.
// Only the current start may publish a frame or geometry; a pause or display change can race.

import AppKit
import CoreImage
import ScreenCaptureKit

final class Eyes: NSObject, SCStreamOutput, SCStreamDelegate {
    static let width = 1280
    nonisolated(unsafe) static var agent: (() -> CGPoint)?
    var onBlind: (() -> Void)?
    private(set) var area = CGRect.zero
    private(set) var came = 0

    private var stream: SCStream?
    private var hidden: Set<pid_t> = []
    private var newest: CVPixelBuffer?
    private var encoded: Data?
    private var open = false
    private var captureID = 0
    private let lock = NSLock()
    private let queue = DispatchQueue(label: "eyes", qos: .userInteractive)
    private let context = CIContext()

    func start() async throws {
        let id = begin()
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        let capture = try CaptureSource(content)
        let source = SCStream(filter: capture.filter, configuration: capture.configuration, delegate: self)
        try source.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        hidden = capture.hidden
        guard install(source, in: capture.area, for: id) else { throw CancellationError() }
        try await source.startCapture()
        if !current(source) {
            try? await source.stopCapture()
            throw CancellationError()
        }
    }

    /// Leaves out what has appeared since the start: a question of macOS may come up at any time.
    func hide(_ apps: Set<pid_t>) {
        lock.lock()
        let isKnown = apps.isSubset(of: hidden), source = stream
        hidden.formUnion(apps)
        lock.unlock()
        guard !isKnown, let source else { return }
        Task.detached {
            guard let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false), let capture = try? CaptureSource(content) else { return }
            try? await source.updateContentFilter(capture.filter)
        }
    }

    func stop() {
        lock.lock()
        captureID += 1
        let previous = stream
        stream = nil
        open = false
        newest = nil
        encoded = nil
        lock.unlock()
        previous?.stopCapture { _ in }
    }

    func blind() {
        lock.lock()
        let was = open
        newest = nil
        encoded = nil
        lock.unlock()
        if was { onBlind?() }
    }

    /// The newest picture itself, to compare with others.
    var picture: CVPixelBuffer? { lock.lock(); defer { lock.unlock() }; return newest }

    func look() -> Data? {
        lock.lock()
        let picture = newest, cached = encoded
        lock.unlock()
        if let cached { return cached }
        guard let picture else { return nil }
        let jpeg = context.jpegRepresentation(
            of: CIImage(cvPixelBuffer: picture),
            colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
            options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.8]
        )
        lock.lock()
        if newest === picture { encoded = jpeg }
        lock.unlock()
        return jpeg
    }

    func pointer() -> (Int, Int)? {
        guard let p = Eyes.agent?() ?? CGEvent(source: nil)?.location, area.width > 1, area.contains(p) else { return nil }
        return (Int((p.x - area.minX) / (area.width - 1) * 999), Int((p.y - area.minY) / (area.height - 1) * 999))
    }

    func stream(_ source: SCStream, didOutputSampleBuffer buffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen,
              let info = (CMSampleBufferGetSampleAttachmentsArray(buffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]])?.first,
              let status = info[.status] as? Int, status == SCFrameStatus.complete.rawValue,
              let picture = buffer.imageBuffer else { return }
        lock.lock()
        if open, source === stream {
            newest = picture
            encoded = nil
            came += 1
        }
        lock.unlock()
    }

    func stream(_ source: SCStream, didStopWithError error: Error) {
        FileHandle.standardError.write("capture stopped: \(error)\n".data(using: .utf8)!)
        if current(source) { blind() }
    }

    private func begin() -> Int {
        lock.lock(); defer { lock.unlock() }
        captureID += 1
        return captureID
    }

    private func install(_ source: SCStream, in frame: CGRect, for id: Int) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard id == captureID else { return false }
        stream = source
        area = frame
        open = true
        return true
    }

    private func current(_ source: SCStream) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return stream === source
    }
}
