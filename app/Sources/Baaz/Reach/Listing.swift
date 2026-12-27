// The controls on the screen with a number each (see Numbering), for the model to choose from. It says "#7", and #7 is
// looked up again here just before anything goes there. What lies on top comes first: an open menu or
// popover, then the window, then the menu bar, and last the names of what has to be scrolled to.

import AppKit

struct Listing: Sendable {
    static let most = 130, mostAway = 16, mostSwitches = 60, mostFiles = 30, mostFurther = 70

    let id: Int
    let pid: pid_t
    let app: String, window: String
    private let around: Around, scrolls: [ScrollState]
    nonisolated(unsafe) private(set) var numbered: [Control]
    private let numbers: [Int], places: [Int: Int]
    private let away: [Control]
    nonisolated(unsafe) private let focused: AXUIElement?
    private let caret: String
    private let isCut: Bool, page: PageNews?

    init(_ scene: Scene, id: Int, pid: pid_t, app: String, around: Around = Around()) {
        (self.id, self.pid, self.app, self.around, scrolls) = (id, pid, app, around, scene.scrolls)
        window = scene.title
        focused = scene.focused
        caret = scene.caret
        page = scene.page
        let screen = CGDisplayBounds(CGMainDisplayID())
        var seen: Set<String> = [], top: [Control] = [], body: [Control] = [], bar: [Control] = [], away: [Control] = []
        var further: [Control] = []
        for control in scene.controls {
            guard control.away.isEmpty else {
                if control.isInPage, !control.title.isEmpty { further.append(control) } else { away.append(control) }
                continue
            }
            // A sliver is something that is just sliding in or out.
            guard let at = control.visibleCenter, screen.contains(at), min(control.frame.width, control.frame.height) >= 5 else { continue }
            // A row and the text in it are one thing to click on.
            guard seen.insert("\(control.isField)|\(control.label)|\(Int(at.x) / 6)|\(Int(at.y) / 6)").inserted else { continue }
            if control.role == "AXMenuBarItem" { bar.append(control) } else if control.layer.isEmpty { body.append(control) } else { top.append(control) }
        }
        let all = around.dock.menu + top + body + bar
        // The Dock may be hidden, and then its icons lie below the screen.
        numbered = all.prefix(Self.most) + around.dock.items.filter { screen.contains($0.center) } + around.desktop.filter { screen.contains($0.center) }.prefix(Self.mostFiles) + further.prefix(Self.mostFurther)
        numbers = Numbering.shared.numbers(for: numbered, in: pid)
        places = Dictionary(zip(numbers, numbered.indices)) { first, _ in first }
        let named = away.filter { !$0.title.isEmpty }
        self.away = Array(named.filter { $0.role != "AXSwitch" }.prefix(Self.mostAway)) + Array(named.filter { $0.role == "AXSwitch" }.prefix(Self.mostSwitches))
        isCut = scene.isCut || all.count > Self.most
    }

    func control(_ number: Int) -> Control? { places[number].map { numbered[$0] } }

    /// The apps of macOS that are asking the user something now.
    var asking: Set<pid_t> { around.asking }

    var isFinder: Bool { AppHabits.isFinder(NSRunningApplication(processIdentifier: pid)?.bundleIdentifier ?? "") }

    func dockIcon(at point: CGPoint) -> String? { around.dock.items.first { $0.frame.contains(point) }?.label }

    func name(_ number: Int) -> String? {
        guard let control = control(number) else { return nil }
        return control.title.isEmpty ? nil : control.title
    }

    /// `place` turns a point on the screen into the units of the model.
    func message(_ place: (CGPoint) -> (Int, Int)) -> [String: Any] {
        let here = numbered.enumerated().map { index, control in
            let (x, y) = place(control.visibleCenter ?? control.center)
            let isFocused = focused.map { CFEqual($0, control.element) } ?? false
            return Self.item(control, numbers[index]).merging(["x": x, "y": y, "focused": isFocused, "caret": isFocused ? caret : ""]) { $1 }
        }
        let page: [String: Any] = page.map { ["address": $0.address, "headings": $0.headings, "loaded": $0.isLoaded, "texts": $0.texts] } ?? [:]
        return ["type": "controls", "id": id, "page": page, "app": String(app.prefix(200)), "window": String(window.prefix(300)), "more": isCut,
                "apps": around.message, "asking": !around.asking.isEmpty, "scrolls": scrolls.map { state in let (x, y) = place(state.center); return ["x": x, "y": y, "at": state.percent] },
                "items": here + away.map { Self.item($0, 0) }]
    }

    private static func item(_ control: Control, _ number: Int) -> [String: Any] {
        var item: [String: Any] = ["n": number, "kind": control.kind, "name": control.title]
        if !control.value.isEmpty, control.value != control.label { item["value"] = control.value }
        if !control.state.isEmpty { item["on"] = control.state != "0" }
        if control.isGreyed { item["greyed"] = true }
        if !control.about.isEmpty { item["about"] = control.about }
        if !control.note.isEmpty { item["note"] = String(control.note.prefix(200)) }
        if !control.layer.isEmpty { item["layer"] = control.layer }
        if !control.away.isEmpty { item["away"] = control.away }
        return item
    }
}
