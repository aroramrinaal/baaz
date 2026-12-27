// Chrome finishes what is typed in the address bar from the history, with its own part selected, and Return then
// opens that page instead of what was typed. So its part goes away first. The trap is described in Benson (MIT).

import ApplicationServices
import Foundation

enum AddressBar {
    /// Only when the browser has added something to what Baaz has typed. Only on Reach's queue.
    static func hasAddition(in place: Place) -> Bool {
        guard AppHabits.isBrowser(place.app), place.spot.isField, !place.spot.inPage else { return false }
        guard let field = AXRead.element(AXRead.value(AXRead.app(place.pid), "AXFocusedUIElement")) else { return false }
        let values = AXRead.values(field, ["AXValue", "AXSelectedTextRange"])
        guard let text = AXRead.text(values["AXValue"]), let held = values["AXSelectedTextRange"], CFGetTypeID(held) == AXValueGetTypeID() else { return false }
        var range = CFRange()
        guard AXValueGetValue(held as! AXValue, .cfRange, &range) else { return false }
        return range.location > 0 && range.length > 0 && range.location + range.length >= (text as NSString).length
    }
}
