// What is in the Dock, by name and place, and the menu of one of its icons while that is open. A model that
// goes by the picture alone takes one icon for the one beside it. Only on Reach's queue.

import AppKit
import ApplicationServices

enum DockReader {
    static let layer = "Dock", menuLayer = "Dock menu"
    private static let asked = ["AXRole", "AXSubrole", "AXTitle", "AXDescription", "AXHelp", "AXPosition", "AXSize", "AXIsApplicationRunning", "AXShownMenuUIElement"]

    struct Found { var items: [Control] = [], menu: [Control] = [] }

    static func read() -> Found {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else { return Found() }
        let pid = app.processIdentifier
        var found = Found()
        for list in AXRead.elements(AXRead.value(AXRead.app(pid), "AXChildren")) where AXRead.text(AXRead.value(list, "AXRole")) == "AXList" {
            for item in AXRead.elements(AXRead.value(list, "AXChildren")) {
                let values = AXRead.values(item, asked)
                guard let role = AXRead.text(values["AXRole"]), let frame = AXRead.frame(values), let label = ControlWalk.label(of: item, values, secure: false) else { continue }
                var control = Control(element: item, role: role, label: label, frame: frame)
                (control.layer, control.owner) = (layer, pid)
                switch AXRead.text(values["AXSubrole"]) {
                case "AXApplicationDockItem": if values["AXIsApplicationRunning"] as? Bool != true { control.value = "not running" }
                case "AXMinimizedWindowDockItem": control.value = "minimized window"
                case "AXTrashDockItem": break
                default: control.value = "folder or file"
                }
                found.items.append(control)
                if let menu = AXRead.element(values["AXShownMenuUIElement"]) { found.menu += entries(of: menu, pid: pid, depth: 0) }
            }
        }
        return found
    }

    /// The icon whose menu is open now.
    static func menuOwner() -> String? {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else { return nil }
        for list in AXRead.elements(AXRead.value(AXRead.app(app.processIdentifier), "AXChildren")) {
            for item in AXRead.elements(AXRead.value(list, "AXChildren")) {
                let values = AXRead.values(item, ["AXTitle", "AXShownMenuUIElement"])
                if AXRead.element(values["AXShownMenuUIElement"]) != nil { return AXRead.text(values["AXTitle"]) }
            }
        }
        return nil
    }

    /// Also what is in a submenu, once that shows.
    private static func entries(of menu: AXUIElement, pid: pid_t, depth: Int) -> [Control] {
        guard depth < 3 else { return [] }
        var all: [Control] = []
        for item in AXRead.elements(AXRead.value(menu, "AXChildren")).prefix(40) {
            let values = AXRead.values(item, ["AXRole", "AXTitle", "AXPosition", "AXSize", "AXEnabled", "AXChildren"])
            guard let title = AXRead.text(values["AXTitle"]), let frame = AXRead.frame(values), frame.width > 1, frame.height > 1, values["AXEnabled"] as? Bool != false else { continue }
            var control = Control(element: item, role: "AXMenuItem", label: ControlWalk.short(title), frame: frame)
            (control.layer, control.owner) = (menuLayer, pid)
            all.append(control)
            for sub in AXRead.elements(values["AXChildren"]) { all += entries(of: sub, pid: pid, depth: depth + 1) }
        }
        return all
    }
}
