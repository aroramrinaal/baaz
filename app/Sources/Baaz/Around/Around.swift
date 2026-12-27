// What there is besides the app in front: the running apps, the Dock and the desktop.

import Foundation

struct Around {
    var apps: [AppList.Entry] = []
    var dock = DockReader.Found()
    var desktop: [Control] = []
    /// macOS is asking the user for a permission or a password.
    var asking: Set<pid_t> = []

    /// Only on Reach's queue.
    static func now() -> Around { Around(apps: AppList.shared.now(), dock: DockReader.read(), desktop: DesktopReader.read(), asking: SystemQuestions.showing) }

    /// For the brain.
    var message: [[String: Any]] { apps.map { ["n": $0.number, "name": String($0.name.prefix(100)), "front": $0.isInFront, "hidden": $0.isHidden] } }
}
