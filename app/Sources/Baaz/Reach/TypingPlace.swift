// Where typed text would go: a text field, a secure one, or somewhere that letters are shortcuts.

import AppKit
import ApplicationServices
import Carbon.HIToolbox

enum TypingPlace {
    case field, secure, other

    static func now(_ pid: pid_t) -> TypingPlace {
        guard let focused = AXRead.element(AXRead.value(AXRead.app(pid), "AXFocusedUIElement")) else { return IsSecureEventInputEnabled() ? .secure : .other }
        let values = AXRead.values(focused, ["AXRole", "AXSubrole"])
        let role = AXRead.text(values["AXRole"])
        if AXRead.isSecure(role: role, subrole: AXRead.text(values["AXSubrole"])) { return .secure }
        if let role, Control.fields.contains(role) { return .field }
        // Something in front hides passwords from others, and it is not a field we can see.
        if IsSecureEventInputEnabled() { return .secure }
        // Editors on web pages are often groups that take text.
        var settable = DarwinBoolean(false)
        let takesText = AXUIElementIsAttributeSettable(focused, "AXSelectedText" as CFString, &settable) == .success && settable.boolValue
        return takesText && AXRead.value(focused, "AXSelectedTextRange") != nil ? .field : .other
    }
}
