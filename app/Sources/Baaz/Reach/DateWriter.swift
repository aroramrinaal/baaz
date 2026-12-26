// Puts a date into a date field at once, instead of by way of its parts or a calendar. The time that was
// there stays, unless a new one comes with it. It reads the field again to see whether it took the date.

import ApplicationServices
import Foundation

enum DateWriter {
    static let roles: Set<String> = ["AXDateTimeArea", "AXDateField", "AXTimeField"]

    /// "2026-12-30", "2026-12-30 17:30" or "17:30".
    static func read(_ text: String, keeping old: Date, _ calendar: Calendar = .current) -> Date? {
        guard let match = text.trimmingCharacters(in: .whitespaces).wholeMatch(of: #/(?:(\d{4})-(\d{1,2})-(\d{1,2}))?[ T]*(?:(\d{1,2}):(\d{2}))?/#), !match.output.0.isEmpty else { return nil }
        var parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: old)
        if let year = match.output.1, let month = match.output.2, let day = match.output.3 { (parts.year, parts.month, parts.day) = (Int(year), Int(month), Int(day)) }
        if let hour = match.output.4, let minute = match.output.5 { (parts.hour, parts.minute) = (Int(hour), Int(minute)) }
        guard let date = calendar.date(from: parts), calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date) == parts else { return nil }
        return date
    }

    static func write(_ text: String, into control: Control) -> String? {
        let old = AXRead.value(control.element, "AXValue") as? Date
        guard let date = read(text, keeping: old ?? .now) else { return "a date is written as \"2026-12-30\", \"2026-12-30 17:30\" or \"17:30\"" }
        guard AXUIElementSetAttributeValue(control.element, "AXValue" as CFString, date as CFDate) == .success else { return "that field does not take a date at once; click its parts and type them" }
        let now = AXRead.value(control.element, "AXValue") as? Date
        return now.map { abs($0.timeIntervalSince(date)) < 61 } == true ? nil : "the field did not keep the date"
    }
}
