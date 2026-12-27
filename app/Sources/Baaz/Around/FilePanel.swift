// save!"shop","~/Desktop/lists" and pick!"~/Desktop/photo.png": fills in the dialog in which an app asks
// where to save or what to open. By hand that is a name, a menu of places, a list of folders and a button,
// and it goes wrong at every one of them. The keys go through the gate; here is only what looks at it.

import ApplicationServices
import AppKit

enum FilePanel {
    static let nameField = "saveAsNameTextField", pathField = "PathTextField"

    struct Found { let name: AXUIElement?, button: AXUIElement?, menus: [AXUIElement] }

    /// The dialog that is open in the app in front. Only on Reach's queue.
    static func open() -> Found? {
        guard let front = SystemQuestions.front, front.processIdentifier != getpid() else { return nil }
        let app = AXRead.app(front.processIdentifier)
        for window in AXRead.elements(AXRead.value(app, "AXWindows")) {
            for panel in [window] + AXRead.elements(AXRead.value(window, "AXChildren")).filter({ AXRead.text(AXRead.value($0, "AXRole")) == "AXSheet" }) {
                let id = AXRead.text(AXRead.value(panel, "AXIdentifier")) ?? ""
                guard id == "save-panel" || id == "open-panel" else { continue }
                return Found(name: find(nameField, in: panel).first, button: find("OKButton", in: panel).first, menus: find(nil, in: panel))
            }
        }
        return nil
    }

    /// The name in a save dialog, when that button is the one that saves. Only on Reach's queue.
    static func nameSaved(by button: AXUIElement) -> String? {
        guard AXRead.text(AXRead.value(button, "AXIdentifier")) == "OKButton", let panel = open(), let name = panel.name, let own = panel.button, CFEqual(own, button) else { return nil }
        let shown = panel.menus.map(value).filter { !$0.isEmpty }.joined(separator: ", ")
        return "“\(value(name))”" + (shown.isEmpty ? "" : " (the dialog showed: \(shown))")
    }

    /// For the model, since nothing on the screen shows that a file was written.
    static func outcome(of name: String) async -> String {
        await wait(atMost: 1500) { open() == nil } ? "It was saved as \(name)." : "The dialog is still open; it may be asking something, so look at it."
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
        guard let front = SystemQuestions.front, let focused = AXRead.element(AXRead.value(AXRead.app(front.processIdentifier), "AXFocusedUIElement")) else { return false }
        return AXRead.text(AXRead.value(focused, "AXIdentifier")) == id
    }

    static func focus(_ field: AXUIElement) { AXUIElementSetAttributeValue(field, "AXFocused" as CFString, kCFBooleanTrue) }

    static func value(_ field: AXUIElement) -> String { AXRead.text(AXRead.value(field, "AXValue")) ?? "" }

    /// Those with that identifier, or without one all drop-downs: the folder and the format.
    private static func find(_ id: String?, in panel: AXUIElement) -> [AXUIElement] {
        var found: [AXUIElement] = []
        var waiting = AXRead.elements(AXRead.value(panel, "AXChildren")), looked = 0
        while !waiting.isEmpty, looked < 150 {
            let next = waiting.removeFirst()
            looked += 1
            let values = AXRead.values(next, ["AXIdentifier", "AXRole", "AXChildren"])
            if let id { if AXRead.text(values["AXIdentifier"]) == id { return [next] } } else if AXRead.text(values["AXRole"]) == "AXPopUpButton" { found.append(next) }
            // The list of files is long and holds none of it.
            if !["AXOutline", "AXTable", "AXBrowser", "AXList"].contains(AXRead.text(values["AXRole"]) ?? "") { waiting += AXRead.elements(values["AXChildren"]) }
        }
        return found
    }
}
