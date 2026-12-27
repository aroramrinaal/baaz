// Reads the place an action would land on. It asks for what is at a point or has the keyboard, then goes
// up through what that is in, to the window. Only on Reach's queue; it ends by its deadline, and what it
// has not learned by then stays unknown.

import AppKit
import ApplicationServices
import Carbon.HIToolbox

struct PlaceReader {
    private static let asked = ["AXRole", "AXSubrole", "AXTitle", "AXDescription", "AXPlaceholderValue", "AXHelp", "AXPosition", "AXSize", "AXChildren", "AXParent", "AXURL"]
    /// Parts of a page or window that only hold other things.
    private static let areas: Set<String> = [
        "AXWebArea", "AXGroup", "AXScrollArea", "AXSplitGroup", "AXList", "AXTable", "AXOutline", "AXLayoutArea", "AXToolbar", "AXTabGroup", "AXBrowser", "AXMenu",
    ]
    private static let highest = 120

    private var place = Place()
    private var text: Spot?
    private var container: AXUIElement?
    private var said = ""
    private let deadline = Clock.ms() + 500
    private var isLate: Bool { Clock.ms() >= deadline }

    // What to look at

    static func at(_ point: CGPoint) -> Place {
        guard let hit = hit(point) else { return front() }
        var place = PlaceReader().read(hit, takesKeys: false)
        if place.spot.sort == .unknown, isTabStrip(hit, at: point, in: place.app) { place.spot = Spot(sort: .background, role: "AXTabGroup") }
        guard place.spot.sort == .unknown else { return place }
        return fieldInUse(place.pid, at: point) ?? below(place.pid, at: point) ?? place
    }

    /// Chrome's suggestions open over the address bar and say nothing about themselves, so a second click
    /// there landed on something unknown. Only one line: a menu may lie over a big text.
    private static func fieldInUse(_ pid: pid_t, at point: CGPoint) -> Place? {
        guard let focused = AXRead.element(AXRead.value(AXRead.app(pid), "AXFocusedUIElement")) else { return nil }
        let place = PlaceReader().read(focused, takesKeys: true)
        return place.spot.isField && place.spot.frame.height <= 60 && place.spot.frame.contains(point) ? place : nil
    }

    /// Some apps keep an invisible window over everything. The click goes through it, so the look does too.
    private static func below(_ pid: pid_t, at point: CGPoint) -> Place? {
        let owners = owners(at: point)
        guard !owners.contains(pid) else { return nil }
        for owner in owners {
            guard let under = Trace.hit(owner, at: point) else { continue }
            let place = PlaceReader().read(under, takesKeys: false)
            if place.spot.sort != .unknown { return place }
        }
        return nil
    }

    /// A browser names its tabs and buttons, so the bare window along the top has nothing on it to press.
    private static func isTabStrip(_ hit: AXUIElement, at point: CGPoint, in app: String) -> Bool {
        let values = AXRead.values(hit, ["AXRole", "AXPosition", "AXSize"])
        guard AppHabits.isBrowser(app), AXRead.text(values["AXRole"]) == "AXWindow", let frame = AXRead.frame(values) else { return false }
        return (0..<40).contains(point.y - frame.minY)
    }

    /// A control itself, whatever lies over it.
    static func of(_ element: AXUIElement) -> Place { PlaceReader().read(element, takesKeys: false) }

    /// Whether a click there would go to a window of another app.
    static func isCovered(_ point: CGPoint, for pid: pid_t) -> Bool {
        guard let top = owners(at: point).first(where: { $0 != dock }) else { return false }
        return top != pid && !isHelper(top, of: pid)
    }

    private static var dock: pid_t? { NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier }
    /// Open panels and menus may be drawn by a process of the system on behalf of the app.
    private static func isHelper(_ top: pid_t, of pid: pid_t) -> Bool {
        guard let app = NSRunningApplication(processIdentifier: top) else { return true }
        return !SystemQuestions.owns(app) && app.bundleIdentifier?.hasPrefix("com.apple.") == true
    }

    static func focus() -> Place {
        guard AXIsProcessTrusted() else { return front() }
        if openSpotlight() != nil { return Place(app: AppHabits.spotlight, appName: "Spotlight", spot: Spot(sort: .control, role: "AXTextField", subrole: "AXSearchField")) }
        let everything = AXUIElementCreateSystemWide()
        _ = AXRead.app(getpid())  // sets the time limit for every question
        var focused = AXRead.element(AXRead.value(everything, "AXFocusedUIElement"))
        if focused == nil, let app = NSWorkspace.shared.frontmostApplication { focused = AXRead.element(AXRead.value(AXRead.app(app.processIdentifier), "AXFocusedUIElement")) }
        guard let focused, AXRead.pid(focused) != getpid() else { return front() }
        var place = PlaceReader().read(focused, takesKeys: true)
        if AppHabits.isFinder(place.app), !place.spot.isField { place.chosen = chosen(in: focused) }
        return place
    }

    private static func chosen(in list: AXUIElement) -> [String] {
        let values = AXRead.values(list, ["AXSelectedChildren", "AXSelectedRows"])
        let files = AXRead.elements(values["AXSelectedRows"]) + AXRead.elements(values["AXSelectedChildren"])
        return files.prefix(12).compactMap { file in
            let about = AXRead.values(file, ["AXTitle", "AXDescription", "AXFilename", "AXChildren"])
            return AXRead.text(about["AXFilename"]) ?? AXRead.text(about["AXTitle"]) ?? AXRead.text(about["AXDescription"]) ?? firstField(in: AXRead.elements(about["AXChildren"]))
        }
    }

    /// Among icons the name is on the picture in the chosen group, and in a list it is what a field in the row holds.
    private static func firstField(in parts: [AXUIElement]) -> String? {
        var waiting = parts, reads = 0
        while !waiting.isEmpty, reads < 12 {
            let values = AXRead.values(waiting.removeFirst(), ["AXRole", "AXValue", "AXFilename", "AXTitle", "AXChildren"])
            reads += 1
            if AXRead.text(values["AXRole"]) == "AXImage", let name = AXRead.text(values["AXFilename"]) ?? AXRead.text(values["AXTitle"]) { return name }
            if AXRead.text(values["AXRole"]) == "AXTextField", let name = AXRead.text(values["AXValue"]) { return name }
            waiting += AXRead.elements(values["AXChildren"])
        }
        return nil
    }

    /// Only the app and its window are known.
    private static func front() -> Place {
        guard let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != getpid() else { return Place() }
        var reader = PlaceReader()
        reader.name(app.processIdentifier)
        if AXIsProcessTrusted(), let window = AXRead.window(of: AXRead.app(app.processIdentifier)) { reader.finish(window) }
        if IsSecureEventInputEnabled() { reader.place.spot = Self.secret }
        return reader.place
    }

    private static func hit(_ point: CGPoint) -> AXUIElement? {
        guard AXIsProcessTrusted() else { return nil }
        _ = AXRead.app(getpid())
        var hit: AXUIElement?
        if AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &hit) == .success, let hit, AXRead.pid(hit) != getpid() { return hit }
        // Baaz's bar is there and will step aside, so what counts is what lies under it.
        for pid in owners(at: point) { if let under = Trace.hit(pid, at: point), AXRead.text(AXRead.value(under, "AXRole")) != "AXApplication" { return under } }
        return nil
    }

    private static func windows() -> [[String: Any]] { CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? [] }
    private static func bounds(_ window: [String: Any]) -> CGRect { (window[kCGWindowBounds as String] as? NSDictionary).flatMap { CGRect(dictionaryRepresentation: $0) } ?? .zero }

    /// The apps with a window to be seen there, the frontmost first. The Dock's covers the whole screen.
    private static func owners(at point: CGPoint) -> [pid_t] {
        var found: [pid_t] = []
        for window in windows() where bounds(window).contains(point) && (window[kCGWindowAlpha as String] as? Double ?? 1) > 0 {
            guard let pid = window[kCGWindowOwnerPID as String] as? pid_t, pid != getpid(), !found.contains(pid) else { continue }
            found.append(pid)
        }
        return Array(found.prefix(4))
    }

    /// Spotlight has the keyboard without being the app in front. Closed, it has no window.
    static func openSpotlight() -> NSRunningApplication? {
        for window in windows() {
            guard bounds(window).width >= 300, (window[kCGWindowAlpha as String] as? Double ?? 0) > 0, let pid = window[kCGWindowOwnerPID as String] as? pid_t,
                  let app = NSRunningApplication(processIdentifier: pid), app.bundleIdentifier?.lowercased() == AppHabits.spotlight else { continue }
            return app
        }
        return nil
    }

    // Reading it

    private mutating func name(_ pid: pid_t) {
        let app = NSRunningApplication(processIdentifier: pid)
        place.pid = pid
        place.app = app?.bundleIdentifier ?? ""
        place.appName = app?.localizedName ?? ""
    }

    private func read(_ element: AXUIElement, takesKeys: Bool) -> Place {
        var reader = self
        reader.climb(from: element, takesKeys: takesKeys)
        return reader.place
    }

    private mutating func climb(from element: AXUIElement, takesKeys: Bool) {
        name(AXRead.pid(element))
        var at: AXUIElement? = element, first = true, window: AXUIElement?
        for _ in 0..<Self.highest {
            guard let here = at, !isLate else { break }
            let values = AXRead.values(here, Self.asked)
            guard let role = AXRead.text(values["AXRole"]) else { break }
            let subrole = AXRead.text(values["AXSubrole"]) ?? ""
            if container == nil, role == "AXSheet" || ControlWalk.isDialog(subrole) { container = here }
            if role == "AXWindow" { window = here; break }
            if role == "AXApplication" { break }
            if role == "AXWebArea" {
                place.spot.inPage = true
                if let url = values["AXURL"] as? URL ?? (values["AXURL"] as? String).flatMap(URL.init(string:)), let host = url.host() { place.sites.insert(host, at: 0) }
            }
            if BookmarkHabits.isBar(here, role: role) { place.isBookmark = true }
            consider(here, role: role, subrole: subrole, values: values, first: first, takesKeys: takesKeys)
            first = false
            at = AXRead.element(values["AXParent"])
        }
        if place.spot.sort == .unknown || place.spot.sort == .background, let text, !isLate {
            let inPage = place.spot.inPage
            place.spot = text
            place.spot.inPage = inPage
        }
        // A climb that was cut short may have missed that all of this is inside a password field.
        if isLate, !place.spot.isField { place.spot = Spot() }
        if takesKeys, IsSecureEventInputEnabled(), !place.spot.isField { place.spot = Self.secret }
        finish(window ?? AXRead.window(of: AXRead.app(place.pid)))
        // "Remove from Dock" says nothing without the icon it is about.
        if place.spot.isMenuItem, place.app.lowercased().hasPrefix("com.apple.dock") { place.about = DockReader.menuOwner() ?? "" }
    }

    /// The innermost thing with a job of its own is what gets the click. A field wins over anything in it
    /// but a button or a link, because the text in there is what somebody wrote.
    private mutating func consider(_ element: AXUIElement, role: String, subrole: String, values: [String: CFTypeRef], first: Bool, takesKeys: Bool) {
        let secure = AXRead.isSecure(role: role, subrole: subrole), isField = secure || Control.fields.contains(role)
        if isField {
            guard place.spot.sort != .control || place.spot.role == "AXStaticText" || place.spot.role == "AXGroup" else { return }
            text = nil
            keep(element, role: secure ? "AXSecureTextField" : role, subrole: subrole, label: secure ? "" : ControlWalk.label(of: element, values, secure: false) ?? "", values, secure: secure)
            return
        }
        guard place.spot.sort != .control else { return }
        if ControlWalk.usable.contains(role) || GateRules.quiet.contains(role) || GateRules.quiet.contains(subrole) {
            keep(element, role: role, subrole: subrole, label: ControlWalk.label(of: element, values, secure: false) ?? "", values)
            return
        }
        if takesKeys, first, role != "AXWebArea", TypingPlace.takesText(element) {
            keep(element, role: "AXTextArea", subrole: subrole, label: ControlWalk.label(of: element, values, secure: false) ?? "", values)
            return
        }
        let children = AXRead.elements(values["AXChildren"])
        if !takesKeys, role != "AXWebArea", role != "AXScrollArea", AXRead.actions(element).contains("AXPress") {
            let label = ControlWalk.label(of: element, values, secure: false) ?? text?.label ?? ControlWalk.innerText(children) ?? ""
            // Some pages listen for clicks on all of themselves.
            let frame = AXRead.frame(values) ?? .zero
            if !label.isEmpty || frame.width * frame.height < 160_000 { keep(element, role: role, subrole: subrole, label: label, values); return }
        }
        if text == nil, ["AXStaticText", "AXHeading", "AXImage"].contains(role), let label = ControlWalk.label(of: element, values, secure: false) {
            text = spot(element, role: role, subrole: subrole, label: label, values)
        }
        if first, Self.areas.contains(role), !children.isEmpty {
            var area = spot(element, role: role, subrole: subrole, label: "", values)
            area.sort = .background
            place.spot = area
        }
    }

    private mutating func keep(_ element: AXUIElement, role: String, subrole: String, label: String, _ values: [String: CFTypeRef], secure: Bool = false) {
        let inPage = place.spot.inPage
        place.spot = spot(element, role: role, subrole: subrole, label: label, values)
        place.spot.isSecure = secure
        place.spot.inPage = inPage
    }

    private func spot(_ element: AXUIElement, role: String, subrole: String, label: String, _ values: [String: CFTypeRef]) -> Spot {
        Spot(sort: .control, role: role, subrole: subrole, label: label, inPage: place.spot.inPage, identity: Int(bitPattern: CFHash(element)), frame: AXRead.frame(values) ?? .zero)
    }

    /// The window's title, its dialog and its default button.
    private mutating func finish(_ window: AXUIElement?) {
        guard let window else { return }
        let values = AXRead.values(window, ["AXTitle", "AXSubrole", "AXDefaultButton", "AXChildren"])
        place.window = AXRead.text(values["AXTitle"]) ?? ""
        if place.app == CalmSettings.app { place.section = CalmSettings.section(of: window) }
        if container == nil, ControlWalk.isDialog(AXRead.text(values["AXSubrole"])) { container = window }
        if container == nil { container = AXRead.elements(values["AXChildren"]).first { AXRead.text(AXRead.value($0, "AXRole")) == "AXSheet" } }
        let button = container.flatMap { AXRead.element(AXRead.value($0, "AXDefaultButton")) } ?? AXRead.element(values["AXDefaultButton"])
        if let button { place.defaultButton = ControlWalk.label(of: button, AXRead.values(button, Self.asked), secure: false) ?? "" }
        if let container {
            place.dialog = words(in: container)
            place.hasOneButton = Self.buttons(in: container) == 1
            place.isPathQuestion = AppHabits.isFinder(place.app) && AXRead.text(AXRead.value(container, "AXIdentifier")) == FinderWindow.pathQuestion
        }
    }

    /// How many there are to press, but for the one with the question mark.
    private static func buttons(in dialog: AXUIElement) -> Int {
        var waiting = [dialog], count = 0, reads = 0
        while !waiting.isEmpty, reads < 60, count < 2 {
            let values = AXRead.values(waiting.removeFirst(), ["AXRole", "AXSubrole", "AXChildren", "AXIdentifier"])
            reads += 1
            let role = AXRead.text(values["AXRole"]) ?? ""
            if ["AXTextField", "AXTextArea", "AXCheckBox", "AXPopUpButton", "AXRadioButton", "AXLink", "AXTable", "AXOutline"].contains(role) { return 2 }
            if role == "AXButton" { if AXRead.text(values["AXSubrole"]) != "AXHelpButton" { count += 1 } } else { waiting += AXRead.elements(values["AXChildren"]) }
        }
        return waiting.isEmpty ? count : 2
    }

    private func words(in dialog: AXUIElement) -> String {
        var waiting = [dialog], found: [String] = [], reads = 0
        let end = max(deadline, Clock.ms() + 150)
        while !waiting.isEmpty, found.count < 20, reads < 80, Clock.ms() < end {
            let next = waiting.removeFirst()
            reads += 1
            let values = AXRead.values(next, ["AXRole", "AXSubrole", "AXTitle", "AXDescription", "AXChildren"])
            let role = AXRead.text(values["AXRole"]) ?? ""
            if role == "AXStaticText" || role == "AXHeading", let text = ControlWalk.ownText(next, values) { found.append(ControlWalk.short(text)); continue }
            if !Control.fields.contains(role) { waiting += AXRead.elements(values["AXChildren"]) }
        }
        return found.joined(separator: " ")
    }

    private static let secret = Spot(sort: .control, role: "AXSecureTextField", isSecure: true)
}
