// Puts a slider where it should be, by its value rather than by dragging. Where it takes no value it is moved step by step.

import ApplicationServices
import Foundation

enum SliderWriter {
    /// Where a click brings it near; the last bit is done step by step. Nil for one that stands upright.
    static func place(_ text: String, on slider: Control) -> CGPoint? {
        let frame = slider.frame, values = AXRead.values(slider.element, ["AXMinValue", "AXMaxValue"])
        guard frame.width > frame.height * 2, frame.width > 40, let goal = Double(text.trimmingCharacters(in: CharacterSet(charactersIn: " %"))) else { return nil }
        let least = (values["AXMinValue"] as? NSNumber)?.doubleValue ?? 0, most = (values["AXMaxValue"] as? NSNumber)?.doubleValue ?? 100
        guard most > least else { return nil }
        let part = text.contains("%") || most <= 1 && goal > 1 ? goal / 100 : (goal - least) / (most - least)
        guard (0...1).contains(part) else { return nil }
        return CGPoint(x: frame.minX + 8 + (frame.width - 16) * part, y: frame.midY)
    }

    /// Nil when it stands there now, otherwise what is wrong. Only on Reach's queue.
    static func write(_ text: String, into slider: AXUIElement) -> String? {
        let values = AXRead.values(slider, ["AXMinValue", "AXMaxValue"])
        guard var goal = Double(text.trimmingCharacters(in: CharacterSet(charactersIn: " %"))) else { return "a slider takes a number: fill!#7,\"80\"" }
        let least = (values["AXMinValue"] as? NSNumber)?.doubleValue ?? 0, most = (values["AXMaxValue"] as? NSNumber)?.doubleValue ?? 100
        // "80%" of a slider that goes from 0 to 1.
        if text.contains("%") || most <= 1 && goal > 1 { goal = least + (most - least) * goal / 100 }
        guard goal >= least, goal <= most else { return "it goes from \(least.formatted()) to \(most.formatted())" }
        func now() -> Double { (AXRead.value(slider, "AXValue") as? NSNumber)?.doubleValue ?? AXRead.text(AXRead.value(slider, "AXValue")).flatMap(Double.init) ?? .nan }
        let near = max((most - least) * 0.006, 0.0001)
        if AXUIElementSetAttributeValue(slider, "AXValue" as CFString, goal as CFNumber) == .success {
            for _ in 0..<5 { if abs(now() - goal) <= near { return nil }; usleep(40_000) }
        }
        var last = now()
        let end = Clock.ms() + 2500
        for _ in 0..<400 where abs(last - goal) > near && Clock.ms() < end {
            AXUIElementPerformAction(slider, (last < goal ? "AXIncrement" : "AXDecrement") as CFString)
            var next = last
            for _ in 0..<30 where next == last { usleep(4_000); next = now() }  // a page follows a moment later
            guard next != last, abs(next - goal) < abs(last - goal) else { break }
            last = next
        }
        return abs(now() - goal) <= max(near, (most - least) * 0.03) ? nil : "it stands at \(now().formatted()) and goes no further; drag it"
    }
}
