import AppKit
import CoreImage
import ScreenCaptureKit

/// The newest picture of the main display, without Baaz's own windows, as a JPEG.
final class Eyes: NSObject, SCStreamOutput, SCStreamDelegate {
    static let width = 1280
    nonisolated(unsafe) static var agent: (() -> CGPoint)?
    var onBlind: (() -> Void)?
    private(set) var area = CGRect.zero
    private(set) var came = 0

    private var stream: SCStream?
    private var newest: CVPixelBuffer?
    private var encoded: Data?
    private var open = false
    // A pause or display change can arrive while either ScreenCaptureKit call
    // is suspended. Only the current start may publish a frame or its geometry.
    private var captureID = 0
    private let lock = NSLock()
    private let queue = DispatchQueue(label: "eyes", qos: .userInteractive)
    private let context = CIContext()

    func start() async throws {
        let id = begin()
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        let main = CGMainDisplayID()
        guard let display = content.displays.first(where: { $0.displayID == main }) ?? content.displays.first else {
            throw NSError(domain: "no display", code: 1)
        }
        let ours = content.applications.filter { $0.processID == getpid() }
        let filter = SCContentFilter(display: display, excludingApplications: ours, exceptingWindows: [])

        let config = SCStreamConfiguration()
        config.width = Eyes.width
        config.height = Int((Double(Eyes.width) * display.frame.height / display.frame.width).rounded())
        config.scalesToFit = true
        config.preservesAspectRatio = false
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.colorSpaceName = CGColorSpace.sRGB
        config.minimumFrameInterval = CMTime(value: 1, timescale: 30)
        config.queueDepth = 4
        config.showsCursor = Eyes.agent == nil
        config.capturesAudio = false

        let source = SCStream(filter: filter, configuration: config, delegate: self)
        try source.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        guard install(source, in: display.frame, for: id) else { throw CancellationError() }
        try await source.startCapture()
        if !current(source) {
            try? await source.stopCapture()
            throw CancellationError()
        }
    }

    /// Nothing is captured any more; `start` begins afresh.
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

    /// The last picture is not the screen any more: none is sent, so nothing is clicked either.
    func blind() {
        lock.lock()
        let was = open
        newest = nil
        encoded = nil
        lock.unlock()
        if was { onBlind?() }
    }

    /// The newest picture as a JPEG; nil before the first one. An unchanged screen gives the same bytes again.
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

    /// Where the pointer is in the picture, in RIL's 0...999; nil if it is on another screen.
    func pointer() -> (Int, Int)? {
        guard let p = Eyes.agent?() ?? CGEvent(source: nil)?.location, area.width > 1, area.contains(p) else { return nil }
        return (Int((p.x - area.minX) / (area.width - 1) * 999), Int((p.y - area.minY) / (area.height - 1) * 999))
    }

    // MARK: ScreenCaptureKit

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

    // MARK: Which start is the current one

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
