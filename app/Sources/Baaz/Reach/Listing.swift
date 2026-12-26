// The controls on the screen with a number each, for the model to choose from. It says "#7", and #7 is
// looked up again here just before anything goes there. What lies on top comes first: an open menu or
// popover, then the window, then the menu bar, and last the names of what has to be scrolled to.

import AppKit

struct Listing: Sendable {
    static let most = 130, mostAway = 16

    let id: Int
    let pid: pid_t
    let app: String, window: String
    nonisolated(unsafe) private(set) var numbered: [Control]
    nonisolated(unsafe) private let away: [Control]
    nonisolated(unsafe) private let focused: AXUIElement?
    private let isCut: Bool

    init(_ scene: Scene, id: Int, pid: pid_t, app: String) {
        (self.id, self.pid, self.app) = (id, pid, app)
        window = scene.title
        focused = scene.focused
        let screen = CGDisplayBounds(CGMainDisplayID())
        var seen: Set<String> = [], top: [Control] = [], body: [Control] = [], bar: [Control] = [], away: [Control] = []
        for control in scene.controls {
            guard control.away.isEmpty else { away.append(control); continue }
            // A sliver is something that is just sliding in or out.
            guard let at = control.visibleCenter, screen.contains(at), min(control.frame.width, control.frame.height) >= 5 else { continue }
            // A row and the text in it are one thing to click on.
            guard seen.insert("\(control.isField)|\(control.label)|\(Int(at.x) / 6)|\(Int(at.y) / 6)").inserted else { continue }
            if control.role == "AXMenuBarItem" { bar.append(control) } else if control.layer.isEmpty { body.append(control) } else { top.append(control) }
        }
        let all = top + body + bar
        numbered = Array(all.prefix(Self.most))
        self.away = Array(away.filter { !$0.label.isEmpty || !$0.hint.isEmpty }.prefix(Self.mostAway))
        isCut = scene.isCut || all.count > Self.most
    }

    func control(_ number: Int) -> Control? { numbered.indices.contains(number - 1) ? numbered[number - 1] : nil }

    func name(_ number: Int) -> String? {
        guard let control = control(number) else { return nil }
        let name = control.label.isEmpty ? control.hint : control.label
        return name.isEmpty ? nil : name
    }

    /// `place` turns a point on the screen into the units of the model.
    func message(_ place: (CGPoint) -> (Int, Int)) -> [String: Any] {
        let here = numbered.enumerated().map { index, control in
            let (x, y) = place(control.visibleCenter ?? control.center)
            return Self.item(control, index + 1).merging(["x": x, "y": y, "focused": focused.map { CFEqual($0, control.element) } ?? false]) { $1 }
        }
        return ["type": "controls", "id": id, "app": String(app.prefix(200)), "window": String(window.prefix(300)), "more": isCut, "items": here + away.map { Self.item($0, 0) }]
    }

    private static func item(_ control: Control, _ number: Int) -> [String: Any] {
        var item: [String: Any] = ["n": number, "kind": control.kind, "name": control.label.isEmpty ? control.hint : control.label]
        if !control.value.isEmpty, control.value != control.label { item["value"] = control.value }
        if !control.state.isEmpty { item["on"] = control.state != "0" }
        if !control.layer.isEmpty { item["layer"] = control.layer }
        if !control.away.isEmpty { item["away"] = control.away }
        return item
    }
}
