// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// The display to capture and the settings to capture it with: the main one, without Baaz's own windows, and
// without those in which macOS asks for a permission: they are for the user, and only hide what is under them.
// It is stretched to a square, because the models point much more accurately on one; places on it are
// parts of the width and the height, so nothing has to be turned back.
// How it is used, and which start may publish it, is Eyes' business.

import AppKit
import ScreenCaptureKit

struct CaptureSource {
    let filter: SCContentFilter
    let configuration: SCStreamConfiguration
    let area: CGRect
    /// The apps left out of the picture.
    let hidden: Set<pid_t>

    init(_ content: SCShareableContent) throws {
        let main = CGMainDisplayID()
        guard let display = content.displays.first(where: { $0.displayID == main }) ?? content.displays.first else {
            throw NSError(domain: "no display", code: 1)
        }
        let ours = content.applications.filter { $0.processID == getpid() || SystemQuestions.owns(id: $0.bundleIdentifier) }
        hidden = Set(ours.map(\.processID))
        filter = SCContentFilter(display: display, excludingApplications: ours, exceptingWindows: [])

        let config = SCStreamConfiguration()
        config.width = Eyes.width
        config.height = Eyes.width
        config.scalesToFit = true
        config.preservesAspectRatio = false
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.colorSpaceName = CGColorSpace.sRGB
        config.minimumFrameInterval = CMTime(value: 1, timescale: 30)
        config.queueDepth = 4
        config.showsCursor = Eyes.agent == nil
        config.capturesAudio = false
        configuration = config
        area = display.frame
    }
}
