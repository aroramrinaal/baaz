// A quick note of how an app looks, to tell afterwards whether anything changed. It holds names, places
// and lengths, never what is written in a field; of a secure field not even the length.

import AppKit
import ApplicationServices

struct Trace: Equatable {
    var front: pid_t = 0
    var windows = 0
    var title = ""
    var frame = CGRect.zero
    var minimised = false
    var focus = ""
    /// How many letters are in the field with the caret; -1 when it does not say.
    var written = -1
    /// Where the caret is, and how much is selected.
    var caret = ""
    var children = 0
    /// How far things are scrolled at the point that was asked about.
    var scrolled = ""
    /// A scroll bar was read, so an unchanged place means that nothing moved.
    var hasBar = false
    var target = ""
    var clipboard = 0

    /// Nil when the app tells nothing, so that nobody can say whether something changed.
    static func take(_ pid: pid_t, on hit: AXUIElement? = nil, target: Control? = nil) -> Trace? {
        guard AXIsProcessTrusted() else { return nil }
        let app = AXRead.app(pid)
        let about = AXRead.values(app, ["AXWindows", "AXFocusedUIElement"])
        guard !about.isEmpty else { return nil }
        var trace = Trace()
        trace.front = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? 0
        trace.clipboard = NSPasteboard.general.changeCount
        trace.windows = AXRead.elements(about["AXWindows"]).count
        if let window = AXRead.window(of: app) {
            let values = AXRead.values(window, ["AXTitle", "AXPosition", "AXSize", "AXMinimized", "AXChildren"])
            trace.title = AXRead.text(values["AXTitle"]) ?? ""
            trace.frame = AXRead.frame(values) ?? .zero
            trace.minimised = values["AXMinimized"] as? Bool ?? false
            trace.children = AXRead.elements(values["AXChildren"]).count
        }
        if let focused = AXRead.element(about["AXFocusedUIElement"]) {
            let values = AXRead.values(focused, ["AXRole", "AXSubrole", "AXPosition", "AXSize"])
            let role = AXRead.text(values["AXRole"]) ?? "", subrole = AXRead.text(values["AXSubrole"])
            trace.focus = "\(role) \(subrole ?? "") \(CFHash(focused))"
            if !AXRead.isSecure(role: role, subrole: subrole) {
                let lengths = AXRead.values(focused, ["AXNumberOfCharacters", "AXSelectedTextRange"])
                trace.written = (lengths["AXNumberOfCharacters"] as? Int) ?? -1
                trace.caret = caret(lengths["AXSelectedTextRange"])
            }
        }
        if let hit { (trace.scrolled, trace.hasBar) = place(of: hit) }
        if let target { trace.target = look(of: target) }
        return trace
    }

    /// What is under a point; if it has moved later on, the page was scrolled.
    static func hit(_ pid: pid_t, at point: CGPoint) -> AXUIElement? {
        var hit: AXUIElement?
        return AXUIElementCopyElementAtPosition(AXRead.app(pid), Float(point.x), Float(point.y), &hit) == .success ? hit : nil
    }

    private static func place(of element: AXUIElement) -> (String, Bool) {
        var hasBar = false
        var line = AXRead.frame(AXRead.values(element, ["AXPosition", "AXSize"])).map { "\($0)" } ?? "gone"
        var at: AXUIElement? = element
        for _ in 0..<25 {
            guard let here = at else { break }
            let values = AXRead.values(here, ["AXRole", "AXVerticalScrollBar", "AXParent"])
            if AXRead.text(values["AXRole"]) == "AXScrollArea" {
                if let bar = AXRead.element(values["AXVerticalScrollBar"]), let value = AXRead.value(bar, "AXValue") as? NSNumber { line += " \(value)"; hasBar = true }
                break
            }
            at = AXRead.element(values["AXParent"])
        }
        return (line, hasBar)
    }

    private static func look(of control: Control) -> String {
        let values = AXRead.values(control.element, ["AXRole", "AXTitle", "AXDescription", "AXEnabled", "AXPosition", "AXSize", "AXExpanded", "AXSelected"])
        guard !values.isEmpty else { return "gone" }
        let state = Control.toggles.contains(control.role) ? (AXRead.value(control.element, "AXValue") as? NSNumber)?.stringValue ?? "" : ""
        let words = ["AXTitle", "AXDescription"].map { AXRead.text(values[$0]) ?? "" }.joined(separator: "|")
        let flags = ["AXEnabled", "AXExpanded", "AXSelected"].map { (values[$0] as? Bool).map(String.init) ?? "" }.joined(separator: "|")
        return [words, flags, state, AXRead.frame(values).map { "\($0)" } ?? ""].joined(separator: "|")
    }

    private static func caret(_ value: CFTypeRef?) -> String {
        guard let value, CFGetTypeID(value) == AXValueGetTypeID() else { return "" }
        var range = CFRange()
        return AXValueGetValue(value as! AXValue, .cfRange, &range) ? "\(range.location)+\(range.length)" : ""
    }
}
