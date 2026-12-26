// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// `Baaz look`: start capture, then time a few looks.
// Capture starts off the main actor, because the main thread is blocked until it has.
// --ticks sets how many looks to take, --out writes the last frame to a JPEG file.

import Foundation

enum LookCommand {
    static func run() {
        let eyes = Eyes()
        let ready = DispatchSemaphore(value: 0)
        Task.detached { do { try await eyes.start() } catch { fail("capture: \(error)") }; ready.signal() }
        ready.wait()
        usleep(500_000)
        print("area", eyes.area)
        for _ in 0..<Int(Arguments.number("ticks", 10)) {
            let t = Clock.ms()
            if let jpeg = eyes.look() {
                print(String(format: "%d bytes, took %.1f ms, %d pictures so far", jpeg.count, Clock.ms() - t, eyes.came))
                if let out = Arguments.value("out") { try? jpeg.write(to: URL(fileURLWithPath: out)) }
            } else { print("nothing yet") }
            usleep(100_000)
        }
        eyes.stop()
    }
}
