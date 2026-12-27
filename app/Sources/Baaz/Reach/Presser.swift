// Presses a control through accessibility, after checking that it is still the one that was chosen.
// It says when a click is needed instead. Once a press may have gone out, it never asks for a second.

import ApplicationServices

enum Presser {
    enum Outcome {
        case pressed
        /// Accessibility cannot press it and nothing was sent; a click there would do.
        case click(CGPoint)
        case gone
    }

    /// The control as it is now, or nil when it is no longer there under that role and label.
    static func again(_ control: Control, pid: pid_t) -> Control? {
        if let same = refreshed(control) { return same }
        // A list of files is sorted anew when one changes.
        if control.isFile {
            let files = pid == control.owner && control.layer == DesktopReader.layer ? DesktopReader.read() : ControlWalk.scene(of: pid, detailed: true)?.controls ?? []
            return files.first { $0.isFile && $0.role == control.role && $0.title == control.title }
        }
        // Pages rebuild themselves; the same button may be back as a new element.
        let twins = (ControlWalk.scene(of: pid)?.controls ?? []).filter { $0.role == control.role && $0.label == control.label && $0.isSecure == control.isSecure }
        return twins.count == 1 ? twins[0] : nil
    }

    /// The very same element, whose name may have grown since ("20 February" gets a price once it is known).
    static func still(_ control: Control) -> Control? {
        let values = AXRead.values(control.element, ["AXRole", "AXSubrole", "AXTitle", "AXDescription", "AXPlaceholderValue", "AXHelp", "AXEnabled", "AXPosition", "AXSize", "AXChildren"])
        guard let frame = AXRead.frame(values), min(frame.width, frame.height) >= 5, (values["AXEnabled"] as? Bool) != false, let role = AXRead.text(values["AXRole"]), role == control.role || ["AXTabButton", "AXSwitch"].contains(control.role) else { return nil }
        let now = ControlWalk.label(of: control.element, values, secure: control.isSecure) ?? ""
        guard !control.label.isEmpty, now.hasPrefix(control.label) || control.label.hasPrefix(now) && !now.isEmpty else { return nil }
        var same = Control(element: control.element, role: control.role, label: now, frame: frame, isSecure: control.isSecure, state: control.state)
        (same.layer, same.clip) = (control.layer, control.clip)
        return same
    }

    static func press(_ chosen: Control, pid: pid_t) -> Outcome {
        guard let control = again(chosen, pid: pid) else { return .gone }
        if AXRead.actions(control.element).contains("AXPress") {
            switch AXUIElementPerformAction(control.element, "AXPress" as CFString) {
            case .actionUnsupported, .notImplemented: break
            case .invalidUIElement: return .gone
            // Any other answer may come from an app that is busy with what the press started.
            default: return .pressed
            }
        } else if control.isField, AXUIElementSetAttributeValue(control.element, "AXFocused" as CFString, kCFBooleanTrue) == .success,
                  AXRead.value(control.element, "AXFocused") as? Bool == true {
            return .pressed
        }
        return isOnTop(control) ? .click(control.center) : .gone
    }

    private static func refreshed(_ control: Control) -> Control? {
        let values = AXRead.values(control.element, ["AXRole", "AXSubrole", "AXTitle", "AXDescription", "AXPlaceholderValue", "AXHelp", "AXEnabled", "AXPosition", "AXSize", "AXChildren"])
        guard let role = AXRead.text(values["AXRole"]), let frame = AXRead.frame(values), frame.width > 1, frame.height > 1, (values["AXEnabled"] as? Bool) != false else { return nil }
        let secure = AXRead.isSecure(role: role, subrole: AXRead.text(values["AXSubrole"]))
        guard secure == control.isSecure, secure || role == control.role || ["AXTabButton", "AXSwitch"].contains(control.role) else { return nil }
        guard ControlWalk.label(of: control.element, values, secure: secure) ?? "" == control.label else { return nil }
        return Control(element: control.element, role: control.role, label: control.label, frame: frame, isSecure: secure, state: control.state, layer: control.layer, clip: control.clip)
    }

    /// Whether a click at its centre would reach it. Baaz's own bar lets clicks through.
    private static func isOnTop(_ control: Control) -> Bool {
        let all = AXUIElementCreateSystemWide()
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(all, Float(control.center.x), Float(control.center.y), &hit) == .success, let hit else { return false }
        let owner = AXRead.pid(hit)
        if owner == getpid() { return true }
        guard owner == AXRead.pid(control.element) else { return false }
        // It, something in it, or what it is in.
        return isInside(hit, control.element) || isInside(control.element, hit)
    }

    private static func isInside(_ inner: AXUIElement, _ outer: AXUIElement) -> Bool {
        var at: AXUIElement? = inner
        for _ in 0..<12 {
            guard let here = at else { return false }
            if CFEqual(here, outer) { return true }
            at = AXRead.element(AXRead.value(here, "AXParent"))
        }
        return false
    }
}
