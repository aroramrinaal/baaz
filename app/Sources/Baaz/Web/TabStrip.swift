// The tabs of a browser window, read and closed by accessibility: each has a close button of its own, also in the
// back. With ⌘W the model closed whatever was in front, and all three tabs went when one was meant.
// After Benson's BrowserWindowTabs (MIT), written anew.

import ApplicationServices
import Foundation

struct TabStrip {
    /// What a tab of the browser is listed under, unlike a tab inside a page.
    static let layer = "tabs"

    struct Tab { let element: AXUIElement, title: String, isShown: Bool }
    let tabs: [Tab]

    /// Only on Reach's queue, like all of this.
    static func of(_ window: AXUIElement) -> TabStrip {
        var waiting = [window], found: [Tab] = [], reads = 0
        while !waiting.isEmpty, reads < 400 {
            let values = AXRead.values(waiting.removeFirst(), ["AXRole", "AXChildren"])
            reads += 1
            guard AXRead.text(values["AXRole"]) != "AXWebArea" else { continue }  // a page may have tabs too
            for child in AXRead.elements(values["AXChildren"]) {
                let about = AXRead.values(child, ["AXSubrole", "AXTitle", "AXDescription", "AXValue"])
                guard AXRead.text(about["AXSubrole"]) == "AXTabButton" else { waiting.append(child); continue }
                // In full screen a window may list the same tabs twice.
                guard !found.contains(where: { CFEqual($0.element, child) }) else { continue }
                found.append(Tab(element: child, title: AXRead.text(about["AXTitle"]) ?? AXRead.text(about["AXDescription"]) ?? "", isShown: (about["AXValue"] as? NSNumber)?.boolValue ?? false))
            }
        }
        return TabStrip(tabs: found)
    }

    enum Closing { case closed, stillThere, noButton }

    /// Presses the tab's own button and waits until the tab is gone. A tab without a button is shown first.
    static func close(_ tab: AXUIElement) -> Closing {
        var button = closeButton(of: tab)
        if button == nil {
            AXUIElementPerformAction(tab, "AXPress" as CFString)
            for _ in 0..<20 where button == nil { usleep(40_000); button = closeButton(of: tab) }
        }
        guard let button else { return .noButton }
        AXUIElementPerformAction(button, "AXPress" as CFString)
        for _ in 0..<40 {
            if isGone(tab) { return .closed }
            usleep(40_000)
        }
        return .stillThere
    }

    static func isGone(_ tab: AXUIElement) -> Bool {
        let values = AXRead.values(tab, ["AXRole", "AXParent"])
        guard AXRead.text(values["AXRole"]) != nil, let strip = AXRead.element(values["AXParent"]) else { return true }
        return !AXRead.elements(AXRead.value(strip, "AXChildren")).contains { CFEqual($0, tab) }
    }

    /// The one that mutes the sound has another name.
    private static func closeButton(of tab: AXUIElement) -> AXUIElement? {
        let buttons = AXRead.elements(AXRead.value(tab, "AXChildren")).filter { AXRead.text(AXRead.value($0, "AXRole")) == "AXButton" }
        func name(_ button: AXUIElement) -> String { let about = AXRead.values(button, ["AXTitle", "AXDescription"]); return (AXRead.text(about["AXTitle"]) ?? AXRead.text(about["AXDescription"]) ?? "").lowercased() }
        return buttons.first { name($0).contains("close") } ?? (buttons.count == 1 ? buttons[0] : nil)
    }
}
