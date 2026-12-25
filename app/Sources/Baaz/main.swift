// Entry point for Baaz: the app, its preview, the RIL reader, the overlay preview and the capture check.
// NSApplication.shared is needed for the window server connection capture needs.
// Baaz ril prints each parser step; Baaz overlay runs with dry hands; Baaz look captures.

import AppKit

setvbuf(stdout, nil, _IOLBF, 0)
_ = NSApplication.shared
MainActor.assumeIsolated { Hands.readLayout() }
Session.every = Arguments.number("tick", 100)

func fail(_ message: String) -> Never {
    FileHandle.standardError.write((message + "\n").data(using: .utf8)!)
    exit(1)
}

switch Arguments.mode {
case "app":
    MainActor.assumeIsolated { Panel.run() }

case "preview":
    MainActor.assumeIsolated { Rehearsal.run() }

case "ril":
    var reader = RilReader()
    let text = Arguments.all.dropFirst().joined(separator: " ")
    for (i, c) in text.enumerated() { for step in reader.feed(Substring(String(c))) { print(i + 1, step) } }

case "overlay":
    MainActor.assumeIsolated {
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

case "look":
    let eyes = Eyes()
    let ready = DispatchSemaphore(value: 0)
    Task { do { try await eyes.start() } catch { fail("capture: \(error)") }; ready.signal() }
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

default:
    fail("Baaz [app | preview | ril | overlay | look]")
}
