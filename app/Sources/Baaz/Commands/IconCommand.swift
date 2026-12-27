// `Baaz icon --drill` plays the stories in IconDrill. `Baaz icon --picture FILE` draws the falcon of the menu bar in all
// its moods into a PNG. Neither looks at the screen, so they need no permission.

import AppKit

@MainActor enum IconCommand {
    static func run() {
        if let file = Arguments.value("picture") { return IconSheet.draw(to: file) }
        guard Arguments.has("drill") else { fail("Baaz icon --drill | Baaz icon --picture FILE") }
        Task { exit(await IconDrill.play() == 0 ? 0 : 1) }
        NSApplication.shared.run()
    }
}
