// Walks through a window and collects what can be used there and is in view. Every walk has an end:
// limits on time, depth, places visited and controls found. What was found by then is what there is.

import ApplicationServices
import Foundation

struct ControlWalk {
    private static let mostControls = 400, mostPlaces = 5000, deepest = 60
    private static let asked = ["AXRole", "AXSubrole", "AXTitle", "AXDescription", "AXPlaceholderValue", "AXHelp", "AXEnabled", "AXPosition", "AXSize", "AXChildren"]
    private static let usable: Set<String> = Control.fields.union(Control.toggles).union([
        "AXButton", "AXLink", "AXMenuButton", "AXPopUpButton", "AXTab", "AXMenuItem", "AXMenuBarItem", "AXDisclosureTriangle", "AXRow", "AXCell", "AXIncrementor",
    ])
    /// These are usually only there to look at, but some apps let you press them.
    private static let maybe: Set<String> = ["AXImage", "AXGroup", "AXStaticText", "AXHeading"]
    /// Nothing inside these is a control of its own.
    private static let whole: Set<String> = Control.fields.union(["AXButton", "AXLink", "AXMenuButton", "AXPopUpButton", "AXMenuItem", "AXMenuBarItem", "AXTab", "AXCheckBox", "AXSwitch", "AXRadioButton"])

    private(set) var scene = Scene()
    private let deadline: Double
    private var places = 0
    private var said: [String] = []
    private var inDialog = false

    private init(deadline: Double) { self.deadline = deadline }

    static func scene(of pid: pid_t, within milliseconds: Double = 900) -> Scene? {
        guard AXIsProcessTrusted(), pid != getpid() else { return nil }
        let app = AXRead.app(pid)
        var walk = ControlWalk(deadline: Clock.ms() + milliseconds)
        if let window = AXRead.window(of: app) {
            let about = AXRead.values(window, ["AXTitle", "AXPosition", "AXSize", "AXSubrole", "AXChildren"])
            walk.scene.title = AXRead.text(about["AXTitle"]) ?? ""
            walk.scene.window = AXRead.frame(about) ?? .infinite
            // A sheet has to be answered before anything under it can be used.
            let sheet = AXRead.elements(about["AXChildren"]).first { AXRead.text(AXRead.value($0, "AXRole")) == "AXSheet" }
            walk.inDialog = sheet != nil || isDialog(AXRead.text(about["AXSubrole"]))
            walk.visit(sheet ?? window, clip: walk.scene.window, depth: 0)
            walk.inDialog = false
        }
        for item in AXRead.elements(AXRead.element(AXRead.value(app, "AXMenuBar")).flatMap { AXRead.value($0, "AXChildren") }) {
            walk.menuBar(item)
        }
        walk.scene.dialog = walk.said.joined(separator: " ")
        return walk.scene
    }

    private var isOver: Bool { places >= Self.mostPlaces || scene.controls.count >= Self.mostControls || Clock.ms() >= deadline }

    private mutating func visit(_ element: AXUIElement, clip: CGRect, depth: Int) {
        guard !isOver, depth <= Self.deepest else { return }
        places += 1
        let values = AXRead.values(element, Self.asked)
        guard let role = AXRead.text(values["AXRole"]) else { return }
        let subrole = AXRead.text(values["AXSubrole"])
        let frame = AXRead.frame(values)
        var clip = clip
        if role == "AXWebArea" { scene.hasPage = true }
        if role == "AXScrollArea", let frame { clip = clip.intersection(frame) }
        if role == "AXMenu" {
            guard let frame, frame.width > 1, frame.height > 1 else { return }  // closed
            clip = frame
        }
        let wasInDialog = inDialog
        defer { inDialog = wasInDialog }
        if Self.isDialog(subrole) { inDialog = true }
        if inDialog, said.count < 30, role == "AXStaticText" || role == "AXHeading", let text = Self.ownText(element, values) { said.append(String(text.prefix(300))) }

        let children = AXRead.elements(values["AXChildren"])
        if let frame, frame.width > 1, frame.height > 1, clip.contains(CGPoint(x: frame.midX, y: frame.midY)), (values["AXEnabled"] as? Bool) != false {
            keep(element, role: role, subrole: subrole, values: values, frame: frame)
        }
        guard !Self.whole.contains(role) else { return }
        for child in rows(of: element, role: role) ?? (role == "AXWindow" ? toolbarFirst(children) : children) { visit(child, clip: clip, depth: depth + 1) }
    }

    private mutating func keep(_ element: AXUIElement, role: String, subrole: String?, values: [String: CFTypeRef], frame: CGRect) {
        let secure = AXRead.isSecure(role: role, subrole: subrole)
        guard Self.usable.contains(role) || Self.maybe.contains(role) || secure, let label = Self.label(of: element, values, secure: secure) else { return }
        // Asking what can be done costs another trip, so only for what has a name of its own.
        if !secure, Self.maybe.contains(role), !AXRead.actions(element).contains("AXPress") { return }
        var control = Control(element: element, role: secure ? "AXSecureTextField" : subrole == "AXTabButton" ? "AXTabButton" : role, label: label, frame: frame, isSecure: secure)
        if Control.toggles.contains(role), let on = AXRead.value(element, "AXValue") as? NSNumber { control.state = on.stringValue }
        scene.controls.append(control)
    }

    /// What a control is called. Presser asks again before it acts, so there is one answer for both.
    static func label(of element: AXUIElement, _ values: [String: CFTypeRef], secure: Bool) -> String? {
        let role = AXRead.text(values["AXRole"]) ?? ""
        var label = ["AXTitle", "AXDescription", "AXPlaceholderValue"].lazy.compactMap { AXRead.text(values[$0]) }.first
        if label == nil, !secure {
            if role == "AXStaticText" { label = ownText(element, values) }
            else if usable.contains(role), !Control.fields.contains(role) { label = innerText(AXRead.elements(values["AXChildren"])) }
        }
        return (label ?? AXRead.text(values["AXHelp"]) ?? (secure ? "Password" : nil)).map(short)
    }

    private mutating func menuBar(_ item: AXUIElement) {
        guard !isOver else { return }
        places += 1
        let values = AXRead.values(item, ["AXRole", "AXTitle", "AXPosition", "AXSize", "AXEnabled"])
        guard let title = AXRead.text(values["AXTitle"]), let frame = AXRead.frame(values), frame.width > 1, (values["AXEnabled"] as? Bool) != false else { return }
        scene.controls.append(Control(element: item, role: "AXMenuBarItem", label: Self.short(title), frame: frame))
    }

    /// A window's main buttons come before its content, which may use up the time.
    private func toolbarFirst(_ children: [AXUIElement]) -> [AXUIElement] {
        let bars = children.map { AXRead.text(AXRead.value($0, "AXRole")) == "AXToolbar" }
        return zip(children, bars).filter(\.1).map(\.0) + zip(children, bars).filter { !$0.1 }.map(\.0)
    }

    /// Long lists tell which rows are in view; walking all of a mailbox would use up the time.
    private func rows(of element: AXUIElement, role: String) -> [AXUIElement]? {
        guard ["AXTable", "AXOutline", "AXList"].contains(role) else { return nil }
        let rows = AXRead.elements(AXRead.value(element, role == "AXList" ? "AXVisibleChildren" : "AXVisibleRows"))
        return rows.isEmpty ? nil : rows
    }

    /// The first words inside a control that has no name itself, as in rows and links.
    private static func innerText(_ children: [AXUIElement]) -> String? {
        var waiting = children, found: [String] = [], reads = 0
        while !waiting.isEmpty, found.count < 2, reads < 8 {
            let next = waiting.removeFirst()
            reads += 1
            let values = AXRead.values(next, ["AXRole", "AXSubrole", "AXTitle", "AXDescription", "AXChildren"])
            let role = AXRead.text(values["AXRole"])
            if role == "AXStaticText" || role == "AXImage" || role == "AXHeading" {
                if let text = ownText(next, values) { found.append(text); continue }
            }
            // A field inside a row holds what somebody wrote.
            if !Control.fields.contains(role ?? ""), !AXRead.isSecure(role: role, subrole: AXRead.text(values["AXSubrole"])) { waiting += AXRead.elements(values["AXChildren"]) }
        }
        return found.isEmpty ? nil : found.joined(separator: ", ")
    }

    /// Only for texts that are part of the interface, whose value is the text itself.
    private static func ownText(_ element: AXUIElement, _ values: [String: CFTypeRef]) -> String? {
        let named = AXRead.text(values["AXTitle"]) ?? AXRead.text(values["AXDescription"])
        guard AXRead.text(values["AXRole"]) == "AXStaticText", !AXRead.isSecure(role: nil, subrole: AXRead.text(values["AXSubrole"])) else { return named }
        return AXRead.text(AXRead.value(element, "AXValue")) ?? named
    }

    private static func isDialog(_ subrole: String?) -> Bool {
        ["AXDialog", "AXSystemDialog", "AXApplicationDialog", "AXApplicationAlertDialog", "AXApplicationAlert"].contains(subrole)
    }

    static func short(_ label: String) -> String {
        String(label.split(whereSeparator: \.isWhitespace).joined(separator: " ").prefix(160))
    }
}
