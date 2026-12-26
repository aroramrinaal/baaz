// A day, or a day with a time, as the model writes it: "2026-12-30" or "2026-12-30 17:30".

import EventKit

struct AgendaDate {
    let date: Date
    let hasTime: Bool

    init(_ text: String) throws {
        guard text.contains("-"), let date = DateWriter.read(text, keeping: Calendar.current.startOfDay(for: .now)) else {
            throw Agenda.Trouble("a date is written as \"2026-12-30\" or \"2026-12-30 17:30\"")
        }
        self.init(date, hasTime: text.contains(":"))
    }

    /// Only a time is one on the day of the start.
    init(_ text: String, onDayOf start: AgendaDate) throws {
        guard !text.contains("-") else { self = try AgendaDate(text); return }
        guard let date = DateWriter.read(text, keeping: start.date) else { throw Agenda.Trouble("a time is written as \"17:30\"") }
        self.init(date, hasTime: true)
    }

    /// A new day keeps the time that was there, and a new time the day.
    init(_ text: String, keepingTimeOf old: DateComponents?) throws {
        guard let old, let was = Calendar.current.date(from: old), old.hour != nil || !text.contains("-") else { self = try AgendaDate(text); return }
        guard let date = DateWriter.read(text, keeping: was) else { self = try AgendaDate(text); return }
        self.init(date, hasTime: old.hour != nil || text.contains(":"))
    }

    init(_ text: String, keepingTimeOf event: EKEvent) throws {
        let parts: Set<Calendar.Component> = event.isAllDay ? [.year, .month, .day] : [.year, .month, .day, .hour, .minute]
        try self.init(text, keepingTimeOf: Calendar.current.dateComponents(parts, from: event.startDate))
    }

    init(_ event: EKEvent) { self.init(event.startDate, hasTime: !event.isAllDay) }

    init(_ parts: DateComponents) { self.init(Calendar.current.date(from: parts) ?? .now, hasTime: parts.hour != nil) }

    private init(_ date: Date, hasTime: Bool) { self.date = date; self.hasTime = hasTime }

    var parts: DateComponents { Calendar.current.dateComponents(hasTime ? [.year, .month, .day, .hour, .minute] : [.year, .month, .day], from: date) }

    /// With the weekday and the year, so that a wrong one is noticed.
    var words: String {
        let day = date.formatted(.dateTime.weekday(.wide).day().month(.wide).year().locale(Locale(identifier: "en_IN")))
        let over = date < Calendar.current.startOfDay(for: .now) ? " (that day is already over)" : ""
        return day + (hasTime ? " at \(date.formatted(date: .omitted, time: .shortened))" : "") + over
    }

    static func same(_ parts: DateComponents?, _ date: AgendaDate?) -> Bool {
        guard let parts, let date else { return parts == nil && date == nil }
        let other = AgendaDate(parts)
        return other.hasTime == date.hasTime && other.date == date.date
    }
}
