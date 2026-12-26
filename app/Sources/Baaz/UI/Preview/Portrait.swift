// `Baaz preview --state … --picture FILE`: draws Baaz's own window into a PNG and quits. The window draws
// itself on a plain ground, so nothing else on the screen is in the picture and no permission is needed.

import AppKit

@MainActor enum Portrait {
    static func take(to file: String) {
        DispatchQueue.main.asyncAfter(deadline: .now() + Arguments.number("after", 1.6)) {
            MainActor.assumeIsolated {
                let window = NSApp.windows.filter { $0.isVisible && $0.contentView != nil && $0.frame.width > 60 }.max { $0.frame.height * $0.frame.width < $1.frame.height * $1.frame.width }
                guard let view = window?.contentView, let picture = draw(view) else { fail("There is no window to draw") }
                do { try picture.write(to: URL(fileURLWithPath: file)) } catch { fail("Cannot write \(file)") }
                exit(0)
            }
        }
    }

    private static func draw(_ view: NSView) -> Data? {
        let size = view.bounds.size, scale = 2.0
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        bitmap.size = size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let image = bitmap.cgImage, let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let all = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        // The frost shows what is behind the window, which is not in the picture. This stands in for it.
        context.setFillColor(CGColor(red: 0.80, green: 0.83, blue: 0.86, alpha: 1))
        context.fill(all)
        context.draw(image, in: all)
        return context.makeImage().flatMap { NSBitmapImageRep(cgImage: $0).representation(using: .png, properties: [:]) }
    }
}
