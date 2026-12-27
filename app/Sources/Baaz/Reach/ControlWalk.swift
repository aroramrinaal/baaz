// Walks through a window and collects what can be used there and is in view. Every walk has an end:
// limits on time, depth, places visited and controls found. What was found by then is what there is.

import ApplicationServices
import Foundation

struct ControlWalk {
    private static let mostControls = 400, mostPlaces = 5000, deepest = 60
    private static let asked = ["AXRole", "AXSubrole", "AXTitle", "AXDescription", "AXPlaceholderValue", "AXHelp", "AXEnabled", "AXPosition", "AXSize", "AXChildren", "AXSelected"]
    static let usable: Set<String> = Control.fields.union(Control.toggles).union([
        "AXButton", "AXLink", "AXMenuButton", "AXPopUpButton", "AXTab", "AXMenuItem", "AXMenuBarItem", "AXDisclosureTriangle", "AXRow", "AXCell", "AXIncrementor", "AXSlider", "AXDateTimeArea", "AXTimeField", "AXDateField", "AXColorWell",
    ])
    /// These are usually only there to look at, but some apps let you press them.
    private static let maybe: Set<String> = ["AXImage", "AXGroup", "AXStaticText", "AXHeading"]
    /// Nothing inside these is a control of its own.
    private static let whole: Set<String> = Control.fields.union(["AXButton", "AXLink", "AXMenuButton", "AXPopUpButton", "AXMenuItem", "AXMenuBarItem", "AXTab", "AXCheckBox", "AXSwitch", "AXRadioButton"])

    private(set) var scene = Scene()
    private let deadline: Double
    private var places = 0
    private var said: [String] = []
    private var away = 0
    private var texts: [Captions.Text] = []
    private var inDialog = false
    /// Also what fields hold, what is out of view, and what is in an open menu or popover.
    private let detailed: Bool
    private var layer = ""
    private static let mostAway = 24
    /// In a page they can be pressed all the same, since the page scrolls to them.
    private static let mostAwayInPage = 90
    private let hasSwitchRows: Bool
    private var twins = Twins(), inPage = false, shown: [String] = []
    /// In the suggestions under a field of a page, whose entries do not always say that they can be pressed.
    private var inOptions = false

    private init(deadline: Double, detailed: Bool, hasSwitchRows: Bool) { (self.deadline, self.detailed, self.hasSwitchRows) = (deadline, detailed, hasSwitchRows) }

    static func scene(of pid: pid_t, within milliseconds: Double = 900, detailed: Bool = false) -> Scene? {
        guard AXIsProcessTrusted(), pid != getpid() else { return nil }
        let app = AXRead.app(pid)
        var walk = ControlWalk(deadline: Clock.ms() + milliseconds, detailed: detailed, hasSwitchRows: detailed && SwitchRow.isUsed(in: pid))
        if detailed { walk.openMenus(app) }
        if let window = AXRead.window(of: app) {
            let about = AXRead.values(window, ["AXTitle", "AXPosition", "AXSize", "AXSubrole", "AXChildren"])
            walk.scene.title = AXRead.text(about["AXTitle"]) ?? ""
            walk.scene.window = AXRead.frame(about) ?? .infinite
            // A sheet has to be answered before anything under it can be used.
            let sheet = AXRead.elements(about["AXChildren"]).first { AXRead.text(AXRead.value($0, "AXRole")) == "AXSheet" }
            walk.inDialog = sheet != nil || isDialog(AXRead.text(about["AXSubrole"]))
            walk.layer = sheet != nil ? "sheet" : ""
            walk.visit(sheet ?? window, clip: walk.scene.window, depth: 0)
            walk.inDialog = false
            walk.layer = ""
        }
        for item in AXRead.elements(AXRead.element(AXRead.value(app, "AXMenuBar")).flatMap { AXRead.value($0, "AXChildren") }) {
            walk.menuBar(item)
        }
        if detailed {
            walk.scene.focused = AXRead.element(AXRead.value(app, "AXFocusedUIElement"))
            walk.scene.caret = walk.scene.focused.map(caret) ?? ""
        }
        walk.scene.isCut = walk.isOver
        if detailed, walk.scene.hasPage, let page = WebPage.inFront(of: pid) { walk.scene.page = PageNews(address: page.address, headings: page.headings(), isLoaded: page.isLoaded, texts: walk.shown) }
        if detailed { walk.nameNameless() }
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
        // The rest of a long page: enough of what is out of view is known by now. It had taken most of the time.
        if detailed, inPage, away >= Self.mostAwayInPage, let frame, frame.height <= 1.5, Self.edge(of: clip, at: frame) != nil { return }
        if role == "AXWebArea" { scene.hasPage = true }
        if role == "AXScrollArea", let frame {
            clip = clip.intersection(frame)
            if detailed, scene.scrolls.count < 4, let state = ScrollState.of(element, frame: frame) { scene.scrolls.append(state) }
        }
        if role == "AXMenu" {
            guard let frame, frame.width > 1, frame.height > 1 else { return }  // closed
            clip = frame
        }
        let wasInDialog = inDialog, wasLayer = layer, wasInPage = inPage, wasInOptions = inOptions
        defer { inDialog = wasInDialog; layer = wasLayer; inPage = wasInPage; inOptions = wasInOptions }
        if detailed, inPage, role == "AXList", subrole == nil { (inOptions, layer) = (true, "suggestions") }
        if role == "AXWebArea" { inPage = true }
        if detailed, !inPage, subrole == "AXTabButton" { layer = TabStrip.layer }
        if detailed, !inPage, BookmarkHabits.isBar(element, role: role) { layer = BookmarkHabits.layer }
        if Self.isDialog(subrole) { inDialog = true }
        if role == "AXPopover" { layer = "popover" } else if role == "AXMenu" { layer = "menu" } else if role == "AXSheet" { layer = "sheet" } else if inDialog, !wasInDialog { layer = "dialog" }
        if inDialog, said.count < 30, role == "AXStaticText" || role == "AXHeading", let text = Self.ownText(element, values) { said.append(String(text.prefix(300))) }

        let children = AXRead.elements(values["AXChildren"])
        if detailed, inPage, role == "AXStaticText" || role == "AXHeading", let words = Self.ownText(element, values) {
            twins.meet(Self.short(words))
            if shown.count < 160, let frame, Self.shows(frame, in: clip) { shown.append(String(Self.short(words).prefix(110))) }
        }
        if detailed, role == "AXStaticText" || role == "AXHeading", texts.count < 400, let frame, Self.shows(frame, in: clip), let words = Self.ownText(element, values), words.count <= 60 {
            texts.append(Captions.Text(words: Self.short(words), frame: frame, layer: layer))
        }
        if hasSwitchRows, role == "AXRow", let frame, let row = SwitchRow.read(element, cells: children, isInView: Self.shows(frame, in: clip)) { return keep(row, in: frame, clip: clip) }
        // A popover may reach beyond what it is in.
        if role == "AXPopover", let frame { clip = frame }
        // Chrome presses what is out of view flat against the edge of the page: one point high, or none at all.
        if detailed, inPage, let frame, frame.width > 1, frame.height <= 1.5, let edge = Self.edge(of: clip, at: frame) {
            if away < Self.mostAwayInPage, (values["AXEnabled"] as? Bool) != false, Control.fields.contains(role) || Control.toggles.contains(role) || ["AXLink", "AXButton", "AXPopUpButton", "AXMenuButton"].contains(role) {
                away += 1
                keep(element, role: role, subrole: subrole, values: values, frame: frame, clip: clip, away: edge)
            }
        } else if let frame, frame.width > 1, frame.height > 1, (values["AXEnabled"] as? Bool) != false || detailed && (Control.toggles.contains(role) || inPage && role == "AXButton") {
            if detailed ? Self.shows(frame, in: clip) : clip.contains(CGPoint(x: frame.midX, y: frame.midY)) {
                keep(element, role: role, subrole: subrole, values: values, frame: frame, clip: clip)
            } else if detailed, away < (inPage ? Self.mostAwayInPage : Self.mostAway), Control.fields.contains(role) || Control.toggles.contains(role) || ["AXButton", "AXPopUpButton"].contains(role) {
                away += 1
                keep(element, role: role, subrole: subrole, values: values, frame: frame, clip: clip, away: Self.way(to: frame, from: clip))
            }
        }
        // The menu of a drop-down hangs from its button and has a size once it is open.
        if detailed, Dropdown.roles.contains(role) {
            for child in children where AXRead.text(AXRead.value(child, "AXRole")) == "AXMenu" { visit(child, clip: .infinite, depth: depth + 1) }
        }
        guard !Self.whole.contains(role) else {
            if detailed, inPage, role == "AXLink", let name = Self.label(of: element, values, secure: false) { twins.meet(name) }
            return
        }
        for child in rows(of: element, role: role) ?? (role == "AXWindow" ? toolbarFirst(children) : children) { visit(child, clip: clip, depth: depth + 1) }
    }

    private mutating func keep(_ row: SwitchRow, in place: CGRect, clip: CGRect) {
        let shown = row.frame.flatMap { Self.shows($0, in: clip) ? $0 : nil }
        var control = Control(element: row.element, role: "AXSwitch", label: "", frame: shown ?? place, state: row.state, isGreyed: row.isGreyed, note: row.note)
        (control.called, control.layer, control.clip) = (row.name, layer, clip)
        if shown == nil { control.away = Self.way(to: place, from: clip) }
        add(control)
    }

    private mutating func nameNameless() {
        let captions = Captions(texts: texts)
        for place in scene.controls.indices where scene.controls[place].label.isEmpty {
            let words = captions.name(for: scene.controls[place])
            if !words.isEmpty { scene.controls[place].hint = words }
        }
        for (place, about) in twins.abouts(for: scene.controls) { scene.controls[place].about = about }
    }

    /// Enough of it to be seen and clicked.
    private static func shows(_ frame: CGRect, in clip: CGRect) -> Bool {
        let shown = frame.intersection(clip)
        return !shown.isNull && shown.width >= min(8, frame.width * 0.6) && shown.height >= min(8, frame.height * 0.6)
    }

    private static func edge(of clip: CGRect, at frame: CGRect) -> String? {
        abs(frame.maxY - clip.maxY) <= 3 ? "down" : abs(frame.minY - clip.minY) <= 3 ? "up" : nil
    }

    private static func way(to frame: CGRect, from clip: CGRect) -> String {
        if frame.midY >= clip.maxY - 8 { return "down" }
        if frame.midY <= clip.minY + 8 { return "up" }
        return frame.midX > clip.midX ? "right" : "left"
    }

    private mutating func keep(_ element: AXUIElement, role: String, subrole: String?, values: [String: CFTypeRef], frame: CGRect, clip: CGRect, away: String = "") {
        let secure = AXRead.isSecure(role: role, subrole: subrole)
        guard Self.usable.contains(role) || Self.maybe.contains(role) || secure else { return }
        let named = Self.label(of: element, values, secure: secure)
        // Without a name the model still has the picture, and the place.
        guard let label = named ?? (detailed && !Self.maybe.contains(role) && !["AXRow", "AXCell"].contains(role) ? "" : nil) else { return }
        // Asking what can be done costs another trip, so only for what has a name of its own.
        var isFile = false
        if !secure, Self.maybe.contains(role) {
            let actions = AXRead.actions(element)
            isFile = detailed && actions.contains("AXOpen")
            if !isFile, !actions.contains("AXPress"), !(inOptions && role == "AXStaticText") { return }
        }
        var control = Control(element: element, role: secure ? "AXSecureTextField" : subrole == "AXTabButton" || subrole == "AXSwitch" ? subrole! : role, label: label, frame: frame, isSecure: secure)
        if Control.toggles.contains(role), let on = AXRead.value(element, "AXValue") as? NSNumber { control.state = on.stringValue }
        // Of "Auto", "Light" and "Dark" one is chosen, and off a picture the model took the wrong one.
        if detailed, role == "AXButton", (values["AXSelected"] as? Bool) == true { control.state = "1" }
        control.isGreyed = (values["AXEnabled"] as? Bool) == false
        control.isFile = isFile
        if detailed {
            control.called = subrole.flatMap { Self.windowButtons[$0] } ?? ""
            (control.layer, control.away, control.clip) = (layer, away, clip)
            if label.isEmpty { control.hint = AXRead.text(AXRead.value(element, "AXIdentifier")).map(Self.short) ?? "" }
            if !secure, Self.holding.contains(role) { control.value = Self.held(AXRead.value(element, "AXValue")) }
            // A button called "Date" may show the day that was chosen.
            if inPage, control.value.isEmpty, !label.isEmpty, ["AXPopUpButton", "AXMenuButton"].contains(role), let shown = Self.innerText(AXRead.elements(values["AXChildren"])).map(Self.short), shown != label { control.value = shown }
            // Finder's lists hold each file's name in a field of its own.
            if role == "AXTextField", !control.value.isEmpty, AXRead.actions(element).contains("AXOpen") { (control.called, control.value, control.isFile) = (control.value, "", true) }
        }
        control.isInPage = inPage
        add(control)
    }

    private mutating func add(_ control: Control) {
        scene.controls.append(control)
        if detailed { twins.mark() }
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
        add(Control(element: item, role: "AXMenuBarItem", label: Self.short(title), frame: frame))
    }

    /// They have no names, and a model that does not know what they are clicks windows away.
    private static let windowButtons = ["AXCloseButton": "close this window", "AXMinimizeButton": "minimize this window", "AXFullScreenButton": "full screen", "AXZoomButton": "zoom this window"]
    private static let holding = Control.fields.union(["AXPopUpButton", "AXSlider", "AXIncrementor", "AXDateTimeArea", "AXTimeField", "AXDateField"])

    private static func held(_ value: CFTypeRef?) -> String {
        if let date = value as? Date { return date.formatted(date: .long, time: .shortened) }
        if let number = value as? NSNumber { return number.stringValue }
        return AXRead.text(value).map(written) ?? ""
    }

    private static func caret(in field: AXUIElement) -> String {
        let values = AXRead.values(field, ["AXRole", "AXSubrole", "AXSelectedTextRange", "AXNumberOfCharacters"])
        guard Control.fields.contains(AXRead.text(values["AXRole"]) ?? ""), !AXRead.isSecure(role: nil, subrole: AXRead.text(values["AXSubrole"])),
              let count = (values["AXNumberOfCharacters"] as? NSNumber)?.intValue, count > 0,
              let held = values["AXSelectedTextRange"], CFGetTypeID(held) == AXValueGetTypeID() else { return "" }
        var range = CFRange()
        guard AXValueGetValue(held as! AXValue, .cfRange, &range) else { return "" }
        if range.length >= count { return "all of it is selected" }
        if range.length > 0 { return "a part of it is selected" }
        return range.location >= count ? "caret at the end" : range.location == 0 ? "caret at the beginning" : "caret in the middle"
    }

    /// What stands in a field. Its lines stay apart, or a list looks like one long sentence, and of a long
    /// text there is the beginning and the end, where writing goes on.
    static func written(_ text: String) -> String {
        let part = text.count > 4000 ? text.prefix(400) + "\n" + text.suffix(400) : text[...]
        let lines = part.split(separator: "\n", omittingEmptySubsequences: false).map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
        let line = lines.joined(separator: " ⏎ ").replacingOccurrences(of: "⏎  ⏎", with: "⏎ ⏎").trimmingCharacters(in: .whitespaces)
        return line.count > 190 ? line.prefix(80) + " … " + line.suffix(100) : line
    }

    /// A menu that is open belongs to the item it hangs from, or to nothing but the app.
    private mutating func openMenus(_ app: AXUIElement) {
        let bar = AXRead.element(AXRead.value(app, "AXMenuBar")).flatMap { AXRead.value($0, "AXSelectedChildren") }
        var menus = AXRead.elements(bar).flatMap { AXRead.elements(AXRead.value($0, "AXChildren")) }
        menus += AXRead.elements(AXRead.value(app, "AXChildren")).filter { AXRead.text(AXRead.value($0, "AXRole")) == "AXMenu" }
        for menu in menus { visit(menu, clip: .infinite, depth: 1) }
    }

    /// A window's main buttons come before its content, which may use up the time.
    private func toolbarFirst(_ children: [AXUIElement]) -> [AXUIElement] {
        let bars = children.map { AXRead.text(AXRead.value($0, "AXRole")) == "AXToolbar" }
        return zip(children, bars).filter(\.1).map(\.0) + zip(children, bars).filter { !$0.1 }.map(\.0)
    }

    /// Long lists tell which rows are in view; walking all of a mailbox would use up the time.
    private func rows(of element: AXUIElement, role: String) -> [AXUIElement]? {
        guard ["AXTable", "AXOutline", "AXList"].contains(role) else { return nil }
        // With their switches, all of them count.
        let rows = AXRead.elements(AXRead.value(element, hasSwitchRows && role == "AXOutline" ? "AXRows" : role == "AXList" ? "AXVisibleChildren" : "AXVisibleRows"))
        return rows.isEmpty ? nil : rows
    }

    /// The first words inside a control that has no name itself, as in rows and links.
    static func innerText(_ children: [AXUIElement]) -> String? {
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
    static func ownText(_ element: AXUIElement, _ values: [String: CFTypeRef]) -> String? {
        let named = AXRead.text(values["AXTitle"]) ?? AXRead.text(values["AXDescription"])
        guard AXRead.text(values["AXRole"]) == "AXStaticText", !AXRead.isSecure(role: nil, subrole: AXRead.text(values["AXSubrole"])) else { return named }
        return AXRead.text(AXRead.value(element, "AXValue")) ?? named
    }

    static func isDialog(_ subrole: String?) -> Bool {
        ["AXDialog", "AXSystemDialog", "AXApplicationDialog", "AXApplicationAlertDialog", "AXApplicationAlert"].contains(subrole)
    }

    static func short(_ label: String) -> String {
        String(label.split(whereSeparator: \.isWhitespace).joined(separator: " ").prefix(160))
    }
}
