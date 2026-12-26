// save!"shop","~/Desktop/lists" and pick!"~/Desktop/photo.png": fills in the dialog in which an app asks
// where to save or what to open. By hand that is a name, a menu of places, a list of folders and a button,
// and it goes wrong at every one of them. The keys go through the gate; here is only what looks at it.

import ApplicationServices
import AppKit

enum FilePanel {
    static let nameField = "saveAsNameTextField", pathField = "PathTextField"

    struct Found { let name: AXUIElement?, button: AXUIElement? }

    /// The dialog that is open in the app in front. Only on Reach's queue.
    static func open() -> Found? {
        guard let front = NSWorkspace.shared.frontmostApplication, front.processIdentifier != getpid() else { return nil }
        let app = AXRead.app(front.processIdentifier)
        for window in AXRead.elements(AXRead.value(app, "AXWindows")) {
            for panel in [window] + AXRead.elements(AXRead.value(window, "AXChildren")).filter({ AXRead.text(AXRead.value($0, "AXRole")) == "AXSheet" }) {
                let id = AXRead.text(AXRead.value(panel, "AXIdentifier")) ?? ""
                guard id == "save-panel" || id == "open-panel" else { continue }
                return Found(name: find(nameField, in: panel), button: find("OKButton", in: panel))
            }
        }
        return nil
    }

    static func wait(atMost milliseconds: Double, until isRight: @escaping () -> Bool) async -> Bool {
        let end = Clock.ms() + milliseconds
        while Clock.ms() < end, !Task.isCancelled {
            if await Reach.shared.ask(isRight) { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    /// Whether the keyboard is in the field with that name. Only on Reach's queue.
    static func hasKeyboard(_ id: String) -> Bool {
        guard let front = NSWorkspace.shared.frontmostApplication, let focused = AXRead.element(AXRead.value(AXRead.app(front.processIdentifier), "AXFocusedUIElement")) else { return false }
        return AXRead.text(AXRead.value(focused, "AXIdentifier")) == id
    }

    static func focus(_ field: AXUIElement) { AXUIElementSetAttributeValue(field, "AXFocused" as CFString, kCFBooleanTrue) }

    static func value(_ field: AXUIElement) -> String { AXRead.text(AXRead.value(field, "AXValue")) ?? "" }

    private static func find(_ id: String, in panel: AXUIElement) -> AXUIElement? {
        var waiting = AXRead.elements(AXRead.value(panel, "AXChildren")), looked = 0
        while !waiting.isEmpty, looked < 150 {
            let next = waiting.removeFirst()
            looked += 1
            let values = AXRead.values(next, ["AXIdentifier", "AXRole", "AXChildren"])
            if AXRead.text(values["AXIdentifier"]) == id { return next }
            // The list of files is long and holds none of it.
            if !["AXOutline", "AXTable", "AXBrowser", "AXList"].contains(AXRead.text(values["AXRole"]) ?? "") { waiting += AXRead.elements(values["AXChildren"]) }
        }
        return nil
    }
}
