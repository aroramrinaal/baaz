// choose!#5,"JPEG": opens a drop-down menu and takes the entry with that name, in one step. The entries are
// not to be seen before it is open, and one line too far up in a picture is another entry.

import ApplicationServices
import Foundation

enum Dropdown {
    static let roles: Set<String> = ["AXPopUpButton", "AXMenuButton", "AXComboBox"]

    enum Found { case entry(AXUIElement), trouble(String) }

    /// Opens it if it is not. Only on Reach's queue.
    static func open(_ button: AXUIElement) -> Bool {
        if menu(of: button) != nil { return true }
        guard [.success, .cannotComplete].contains(AXUIElementPerformAction(button, "AXPress" as CFString)) || [.success, .cannotComplete].contains(AXUIElementPerformAction(button, "AXShowMenu" as CFString)) else { return false }
        for _ in 0..<20 {
            if let menu = menu(of: button), !entries(of: menu).isEmpty { return true }
            usleep(40_000)
        }
        return false
    }

    static func isOpen(_ button: AXUIElement) -> Bool { menu(of: button) != nil }

    static func find(_ name: String, in button: AXUIElement) -> Found {
        guard let menu = menu(of: button) else { return .trouble("its menu did not open") }
        let all = entries(of: menu), wanted = MenuPath.plain(name)
        let same = all.filter { $0.name == wanted }, like = all.filter { $0.name.contains(wanted) && !MenuPath.isLoss($0.title, for: wanted) }
        if let entry = same.first ?? (like.count == 1 ? like[0] : nil) { return .entry(entry.element) }
        AXUIElementPerformAction(menu, "AXCancel" as CFString)
        return .trouble("there is no \(name) in it, only: \(all.prefix(40).map(\.title).joined(separator: ", "))")
    }

    private static func menu(of button: AXUIElement) -> AXUIElement? {
        AXRead.elements(AXRead.value(button, "AXChildren")).first {
            let values = AXRead.values($0, ["AXRole", "AXPosition", "AXSize"])
            return AXRead.text(values["AXRole"]) == "AXMenu" && (AXRead.frame(values)?.width ?? 0) > 1
        }
    }

    private static func entries(of menu: AXUIElement) -> [(element: AXUIElement, title: String, name: String)] {
        AXRead.elements(AXRead.value(menu, "AXChildren")).compactMap { item in
            let values = AXRead.values(item, ["AXTitle", "AXValue", "AXDescription", "AXEnabled"])
            // In a web page the words are its value.
            guard let title = AXRead.text(values["AXTitle"]) ?? AXRead.text(values["AXValue"]) ?? AXRead.text(values["AXDescription"]), values["AXEnabled"] as? Bool != false else { return nil }
            return (item, title, MenuPath.plain(title))
        }
    }
}
