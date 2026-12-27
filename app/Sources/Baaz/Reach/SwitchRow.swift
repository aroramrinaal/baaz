// A row of System Settings with a switch in it. A click on the row does nothing, so the switch is what gets
// listed, under the name in the row. Settings greys out what may not be changed and says why in the same row.
// Rows out of view have no places for what is in them, but still tell their names and whether they are on.

import AppKit
import ApplicationServices

struct SwitchRow {
    let element: AXUIElement, name: String, note: String
    private(set) var state = "", isGreyed = false
    /// None while the row is out of view.
    private(set) var frame: CGRect?

    static func isUsed(in pid: pid_t) -> Bool { NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == CalmSettings.app }

    private struct Known { let row: AXUIElement, switched: SwitchRow?, at: Double }
    /// Only on Reach's queue. Reading dozens of rows takes a third of a second, and what is out of view stays as it is.
    nonisolated(unsafe) private static var known: [Int: Known] = [:]
    private static let keeps = 4000.0
    private static let asked = ["AXRole", "AXSubrole", "AXValue", "AXEnabled", "AXPosition", "AXSize"]

    static func read(_ row: AXUIElement, cells: [AXUIElement], isInView: Bool) -> SwitchRow? {
        let key = Int(bitPattern: CFHash(row)), now = Clock.ms()
        if let old = known[key], CFEqual(old.row, row), now - old.at < keeps {
            guard isInView, var switched = old.switched else { return old.switched }
            // Its name stays, the switch itself is asked each time.
            switched.look(AXRead.values(switched.element, asked))
            return switched
        }
        if known.count > 500 { known = [:] }
        let switched = SwitchRow(cells: cells)
        // A row that has just come into being is still empty.
        if switched == nil, cells.allSatisfy({ AXRead.elements(AXRead.value($0, "AXChildren")).isEmpty }) { return nil }
        known[key] = Known(row: row, switched: switched, at: now)
        return switched
    }

    /// Nil when there is no switch in the row, or more than one.
    private init?(cells: [AXUIElement]) {
        var switches: [(AXUIElement, [String: CFTypeRef])] = [], words: [String] = []
        for part in cells.flatMap({ AXRead.elements(AXRead.value($0, "AXChildren")) }).prefix(12) {
            let values = AXRead.values(part, Self.asked)
            if AXRead.text(values["AXSubrole"]) == "AXSwitch" { switches.append((part, values)) }
            if AXRead.text(values["AXRole"]) == "AXStaticText", let text = AXRead.text(values["AXValue"]) { words.append(ControlWalk.short(text)) }
        }
        guard switches.count == 1, let (element, values) = switches.first, let name = words.first else { return nil }
        self.element = element
        self.name = name
        note = words.dropFirst().joined(separator: " ")
        look(values)
    }

    private mutating func look(_ values: [String: CFTypeRef]) {
        state = (values["AXValue"] as? NSNumber)?.stringValue ?? ""
        isGreyed = (values["AXEnabled"] as? Bool) == false
        frame = AXRead.frame(values).flatMap { $0.width > 1 && $0.height > 1 ? $0 : nil }
    }
}
