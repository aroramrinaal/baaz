// Whether a click on a box, an option or a switch has changed it. A menu that was just closing had swallowed one, and a
// form went out without the kind of card in it.

import ApplicationServices
import Foundation

enum ToggleCheck {
    static func state(of control: Control) async -> String? {
        guard Control.toggles.contains(control.role) else { return nil }
        return await Reach.shared.ask { (AXRead.value(control.element, "AXValue") as? NSNumber)?.stringValue }
    }

    /// What to tell the model when nothing came of it; an option that was chosen before stays chosen.
    static func trouble(with control: Control, since before: String?) async -> String? {
        guard let before, !(control.role == "AXRadioButton" && before == "1") else { return nil }
        for _ in 0..<9 {
            try? await Task.sleep(for: .milliseconds(50))
            guard let now = await state(of: control), now == before else { return nil }
        }
        return "The click changed nothing: “\(control.title)” is still \(before == "0" ? "off" : "on")."
    }
}
