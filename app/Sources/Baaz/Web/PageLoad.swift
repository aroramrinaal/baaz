// Whether a page is still on its way. After a click on a link the old page goes on saying that it is loaded; only the
// reload button, which turns into a stop button, tells the truth at once. The way to read it is from Skyfall (MIT).

import Accessibility
import ApplicationServices
import Foundation

final class PageLoad {
    private var known: (window: AXUIElement, button: AXUIElement, atRest: String)?

    /// Only on Reach's queue.
    func isLoading(in pid: pid_t) -> Bool {
        guard let window = AXRead.window(of: AXRead.app(pid)) else { return false }
        if known.map({ !CFEqual($0.window, window) }) ?? true {
            known = Self.button(in: window).map { (window, $0, "") }
        }
        guard let button = known?.button, let now = Self.state(of: button) else { known = nil; return false }
        return now.lowercased().hasPrefix("stop")
    }

    private static let classes: [AnyClass] = [NSArray.self, AXCustomContent.self, NSAttributedString.self, NSDictionary.self, NSString.self]

    static func state(of button: AXUIElement) -> String? {
        let values = AXRead.values(button, ["AXCustomContent", "AXDescription", "AXTitle"])
        // Chrome always calls it "Reload"; what it does now is in here.
        if let data = values["AXCustomContent"] as? Data, let all = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: classes, from: data) as? [AXCustomContent], let now = all.first(where: { !$0.value.isEmpty }) { return now.value }
        return AXRead.text(values["AXDescription"]) ?? AXRead.text(values["AXTitle"])
    }

    static func button(in window: AXUIElement) -> AXUIElement? {
        var waiting = [window], reads = 0
        while !waiting.isEmpty, reads < 400 {
            let element = waiting.removeFirst(), values = AXRead.values(element, ["AXRole", "AXIdentifier", "AXDOMClassList", "AXChildren"])
            reads += 1
            let role = AXRead.text(values["AXRole"])
            if role == "AXWebArea" { continue }
            if role == "AXButton", AXRead.text(values["AXIdentifier"]) == "ReloadButton" || (values["AXDOMClassList"] as? [String])?.contains("ReloadButton") == true { return element }
            waiting += AXRead.elements(values["AXChildren"])
        }
        return nil
    }
}
