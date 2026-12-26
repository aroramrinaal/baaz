// `Baaz controls`: what the model would be told about an app's controls, and how long reading them took.
// --app takes a name (otherwise the app in front), --out writes the list to a file, --times reads it again.
// It needs the Accessibility permission, so it is best started with `open Baaz.app --args controls …`.

import AppKit

enum ControlsCommand {
    static func run() {
        let name = Arguments.value("app")?.lowercased(), done = DispatchSemaphore(value: 0)
        let app = name.flatMap { name in NSWorkspace.shared.runningApplications.first { $0.localizedName?.lowercased() == name } }
        Task.detached {
            var text = Permission.control.isGranted ? "" : "Accessibility is not allowed\n"
            for _ in 0..<max(1, Int(Arguments.number("times", 1))) {
                let start = Clock.ms(), listing = await Reach.shared.listing(id: 1, of: app)
                text += String(format: "%.0f ms\n", Clock.ms() - start)
                let message = listing?.message { (Int($0.x), Int($0.y)) } ?? [:]
                if let data = try? JSONSerialization.data(withJSONObject: message, options: [.sortedKeys, .withoutEscapingSlashes]) { text += String(decoding: data, as: UTF8.self) + "\n" }
            }
            if let out = Arguments.value("out") { try? text.write(toFile: out, atomically: true, encoding: .utf8) } else { print(text) }
            Reach.shared.restNow()
            done.signal()
        }
        done.wait()
    }
}
