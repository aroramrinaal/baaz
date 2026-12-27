// The files on the desktop, as Finder shows them: name and place, and whether a window lies over them.
// Finder is asked, not the disk, so macOS has nothing to ask the user. Only on Reach's queue.

import AppKit
import ApplicationServices

enum DesktopReader {
    static let layer = "desktop", covered = "under a window"
    private static let most = 40

    static func read() -> [Control] {
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else { return [] }
        let pid = finder.processIdentifier, windows = lyingOver()
        var all: [Control] = []
        for area in AXRead.elements(AXRead.value(AXRead.app(pid), "AXChildren")) where AXRead.text(AXRead.value(area, "AXRole")) == "AXScrollArea" {
            for group in AXRead.elements(AXRead.value(area, "AXChildren")) {
                for item in AXRead.elements(AXRead.value(group, "AXChildren")) where all.count < most {
                    let values = AXRead.values(item, ["AXRole", "AXTitle", "AXDescription", "AXPosition", "AXSize"])
                    guard let role = AXRead.text(values["AXRole"]), role == "AXImage", let frame = AXRead.frame(values), let label = AXRead.text(values["AXTitle"]) else { continue }
                    var control = Control(element: item, role: role, label: ControlWalk.short(label), frame: frame)
                    (control.layer, control.owner, control.isFile) = (layer, pid, true)
                    if windows.contains(where: { $0.contains(control.center) }) { control.value = covered }
                    all.append(control)
                }
            }
        }
        return all
    }

    /// The ordinary windows of all apps but Baaz.
    private static func lyingOver() -> [CGRect] {
        let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return all.compactMap { window in
            guard window[kCGWindowLayer as String] as? Int == 0, window[kCGWindowOwnerPID as String] as? pid_t != getpid(), (window[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let bounds = window[kCGWindowBounds as String] as? NSDictionary else { return nil }
            return CGRect(dictionaryRepresentation: bounds)
        }
    }
}
