// The date and time boxes of a web page. They take no whole date, but their parts (month, day, year) go on to the next
// one by themselves, so one click and the digits in the right order are enough, however the browser has arranged them.

import ApplicationServices
import Foundation

enum WebDate {
    struct Plan { let first: AXUIElement, digits: String }

    private static let order = ["year", "month", "day", "hours", "minutes", "am/pm"]

    /// The parts of the field in the order they stand. Only on Reach's queue.
    private static func parts(of field: AXUIElement) -> [(kind: String, element: AXUIElement)] {
        var waiting = [field], found: [(String, AXUIElement)] = [], reads = 0
        while !waiting.isEmpty, reads < 60 {
            let element = waiting.removeFirst(), values = AXRead.values(element, ["AXRole", "AXTitle", "AXDescription", "AXChildren"])
            reads += 1
            if AXRead.text(values["AXRole"]) == "AXIncrementor" {
                let name = (AXRead.text(values["AXTitle"]) ?? AXRead.text(values["AXDescription"]) ?? "").lowercased()
                if let kind = order.first(where: name.hasPrefix) { found.append((kind, element)) }
            } else { waiting = AXRead.elements(values["AXChildren"]) + waiting }
        }
        return found
    }

    static func plan(_ text: String, for field: AXUIElement) -> Plan? {
        let parts = parts(of: field)
        guard let first = parts.first, let date = DateWriter.read(text, keeping: .now) else { return nil }
        let now = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date), isHalved = parts.contains { $0.kind == "am/pm" }
        let hour = now.hour ?? 0
        var digits = ""
        for (index, part) in parts.enumerated() {
            switch part.kind {
            // More than four digits may come, so it does not go on by itself.
            case "year": digits += String(format: "%04d", now.year ?? 0) + (index == parts.count - 1 ? "" : "\t")
            case "month": digits += String(format: "%02d", now.month ?? 0)
            case "day": digits += String(format: "%02d", now.day ?? 0)
            case "hours": digits += String(format: "%02d", isHalved ? (hour + 11) % 12 + 1 : hour)
            case "minutes": digits += String(format: "%02d", now.minute ?? 0)
            default: digits += hour < 12 ? "a" : "p"
            }
        }
        return Plan(first: first.element, digits: digits)
    }

    /// Whether every part holds something, and the day and the year what was meant.
    static func holds(_ text: String, in field: AXUIElement) -> Bool {
        guard let date = DateWriter.read(text, keeping: .now) else { return false }
        let now = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return parts(of: field).allSatisfy { kind, element in
            let held = (AXRead.value(element, "AXValue") as? NSNumber)?.intValue
            switch kind {
            case "year": return held == now.year
            case "month": return held == now.month
            case "day": return held == now.day
            default: return true
            }
        }
    }
}
