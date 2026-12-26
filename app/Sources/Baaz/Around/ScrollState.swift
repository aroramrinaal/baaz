// How far the scrolled parts of a window are, from their scroll bars, and going to their very top or end in
// one step. The model cannot see in a picture whether a list goes on below, so it scrolled for ever.

import ApplicationServices
import Foundation

struct ScrollState {
    let center: CGPoint
    /// 0 at the top, 100 at the end.
    let percent: Int

    static func of(_ area: AXUIElement, frame: CGRect) -> ScrollState? {
        guard frame.height > 100, let bar = AXRead.element(AXRead.value(area, "AXVerticalScrollBar")) else { return nil }
        let values = AXRead.values(bar, ["AXValue", "AXEnabled"])
        guard values["AXEnabled"] as? Bool != false, let at = values["AXValue"] as? NSNumber else { return nil }
        return ScrollState(center: CGPoint(x: frame.midX, y: frame.midY), percent: Int((min(1, max(0, at.doubleValue)) * 100).rounded()))
    }

    /// Nil when it got there, otherwise why not. Only on Reach's queue.
    static func jump(toEnd: Bool, at point: CGPoint) -> String? {
        let trouble = "that cannot be moved in one step; use key!cmd,\(toEnd ? "down" : "up") or scroll!"
        var hit: AXUIElement?
        _ = AXRead.app(getpid())
        guard AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &hit) == .success else { return trouble }
        var at = hit
        for _ in 0..<40 {
            guard let here = at else { break }
            if AXRead.text(AXRead.value(here, "AXRole")) == "AXScrollArea", let bar = AXRead.element(AXRead.value(here, "AXVerticalScrollBar")) {
                let goal = toEnd ? 1.0 : 0.0
                // A long list grows while it is being shown, so the end may move away once or twice.
                for _ in 0..<6 {
                    guard AXUIElementSetAttributeValue(bar, "AXValue" as CFString, goal as CFNumber) == .success else { return trouble }
                    usleep(60_000)
                    if let now = AXRead.value(bar, "AXValue") as? NSNumber, abs(now.doubleValue - goal) < 0.005 { return nil }
                }
                return trouble
            }
            at = AXRead.element(AXRead.value(here, "AXParent"))
        }
        return trouble
    }
}
