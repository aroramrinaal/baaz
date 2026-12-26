// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// `Baaz overlay`: play «...» programs from the arguments on the overlay with dry hands.
// --every spaces the programs, --hold adds time after the last one before quitting.

import AppKit

@MainActor enum OverlayCommand {
    static func run() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let area = CGDisplayBounds(CGMainDisplayID())
        let programs = Arguments.all.filter { $0.hasPrefix("«") }
        let every = Arguments.number("every", 0.8)
        let hands = Hands(area: { area }, dry: true)
        hands.show = { name, points, text in MainActor.assumeIsolated { Overlay.shared.act(name, points, text) } }
        Overlay.shared.cover(area)
        Overlay.shared.working(true)
        for (i, program) in programs.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4 + Double(i) * every) {
                var reader = RilReader()
                for step in reader.feed(Substring(program)) { hands.run(step) { _ in } }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4 + Double(programs.count) * every + Arguments.number("hold", 3)) { exit(0) }
        app.run()
    }
}
