// The bar's right-click menu.

import SwiftUI

struct BarMenu: View {
    @ObservedObject var model: Model

    var body: some View {
        if model.busy { Button("Stop") { model.stop() } }
        if model.state != .off { Button("Pause: Stop Watching the Screen") { model.pause() } }
        Button("Move Back to the Middle") { Panel.home() }
        Button("Permissions…") { WelcomeWindow.show() }
        Divider()
        Button("Quit Baaz") { NSApp.terminate(nil) }
    }
}
