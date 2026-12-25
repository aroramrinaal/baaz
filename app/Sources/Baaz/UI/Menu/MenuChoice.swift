// What the falcon's menu offers. Stop and Pause are there only while there is something to stop.

import AppKit

struct MenuChoice: Identifiable {
    let title: String, symbol: String
    /// Stands a little apart from the ones above it.
    var apart = false
    let act: @MainActor () -> Void
    var id: String { title }

    @MainActor static func all(for model: Model) -> [MenuChoice] {
        var all: [MenuChoice] = []
        if model.busy { all.append(MenuChoice(title: "Stop", symbol: "stop.fill") { model.stop() }) }
        if model.state != .off { all.append(MenuChoice(title: "Pause: Stop Watching the Screen", symbol: "eye.slash") { model.pause() }) }
        all.append(MenuChoice(title: "Move Back to the Middle", symbol: "arrow.down.to.line") { Panel.home() })
        all.append(MenuChoice(title: "Permissions…", symbol: "hand.raised") { WelcomeWindow.show() })
        all.append(MenuChoice(title: "Quit Baaz", symbol: "power", apart: true) { NSApp.terminate(nil) })
        return all
    }
}
