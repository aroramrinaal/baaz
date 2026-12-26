// Reading other apps' interfaces: several attributes in one round trip, each call with a short limit,
// so that an app that hangs cannot hold Baaz up. Never on the main thread; see Reach.

import ApplicationServices

enum AXRead {
    /// Seconds one question may wait for its answer.
    static let patience: Float = 0.25

    /// A limit set on one element covers only that element; set on the system-wide one it covers them all.
    private static let limitEverything: Void = { _ = AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), patience) }()

    static func app(_ pid: pid_t) -> AXUIElement {
        _ = limitEverything
        return AXUIElementCreateApplication(pid)
    }

    /// The attributes that could be read, by name.
    static func values(_ element: AXUIElement, _ names: [String]) -> [String: CFTypeRef] {
        var answer: CFArray?
        guard AXUIElementCopyMultipleAttributeValues(element, names as CFArray, [], &answer) == .success,
              let values = answer as? [CFTypeRef], values.count == names.count else { return [:] }
        var all: [String: CFTypeRef] = [:]
        for (name, value) in zip(names, values) where CFGetTypeID(value) != CFNullGetTypeID() {
            if CFGetTypeID(value) == AXValueGetTypeID(), AXValueGetType(value as! AXValue) == .axError { continue }
            all[name] = value
        }
        return all
    }

    static func value(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var answer: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, name as CFString, &answer) == .success ? answer : nil
    }

    static func text(_ value: CFTypeRef?) -> String? {
        guard let text = value as? String, text.contains(where: { !$0.isWhitespace }) else { return nil }
        return text
    }

    static func element(_ value: CFTypeRef?) -> AXUIElement? {
        guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    static func elements(_ value: CFTypeRef?) -> [AXUIElement] {
        (value as? [CFTypeRef])?.compactMap { element($0) } ?? []
    }

    static func frame(_ values: [String: CFTypeRef]) -> CGRect? {
        guard let at = values["AXPosition"], let size = values["AXSize"], CFGetTypeID(at) == AXValueGetTypeID(), CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
        var origin = CGPoint.zero, extent = CGSize.zero
        guard AXValueGetValue(at as! AXValue, .cgPoint, &origin), AXValueGetValue(size as! AXValue, .cgSize, &extent) else { return nil }
        return CGRect(origin: origin, size: extent)
    }

    static func actions(_ element: AXUIElement) -> [String] {
        var names: CFArray?
        return AXUIElementCopyActionNames(element, &names) == .success ? (names as? [String] ?? []) : []
    }

    static func pid(_ element: AXUIElement) -> pid_t {
        var pid: pid_t = 0
        AXUIElementGetPid(element, &pid)
        return pid
    }

    /// The window that has the keyboard, or else the app's main one.
    static func window(of app: AXUIElement) -> AXUIElement? {
        let found = values(app, ["AXFocusedWindow", "AXMainWindow"])
        return element(found["AXFocusedWindow"]) ?? element(found["AXMainWindow"]) ?? elements(value(app, "AXWindows")).first
    }

    static func isSecure(role: String?, subrole: String?) -> Bool {
        role == "AXSecureTextField" || subrole == "AXSecureTextField"
    }
}
