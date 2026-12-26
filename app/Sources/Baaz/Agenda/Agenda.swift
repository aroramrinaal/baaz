// Reminders and calendar events, written straight into the Mac's own store instead of by way of the
// apps' popovers. Everything it touches gets a short name, R1 or E1, that holds until Baaz is closed, so
// "no, make it Friday" changes the same one. Texts that come back are for the model, not for the user.

import EventKit

actor Agenda {
    static let shared = Agenda()

    enum Kind: String { case reminder, event }
    struct Trouble: Error { let words: String; init(_ words: String) { self.words = words } }

    let store = EKEventStore()
    private var names: [String: String] = [:]
    private var counts: [Kind: Int] = [:]

    // Permission

    func allow(_ kind: Kind) async throws {
        let entity: EKEntityType = kind == .reminder ? .reminder : .event
        if EKEventStore.authorizationStatus(for: entity) == .fullAccess { return }
        let granted = (try? await kind == .reminder ? store.requestFullAccessToReminders() : store.requestFullAccessToEvents()) ?? false
        guard granted else {
            let page = kind == .reminder ? "Reminders" : "Calendars"
            throw Trouble("the user has not allowed Baaz to use \(page) (System Settings, Privacy & Security, \(page)). Do it in the app's own window instead")
        }
    }

    // Names

    func name(_ item: EKCalendarItem) -> String {
        let id = item.calendarItemIdentifier
        if let known = names.first(where: { $0.value == id })?.key { return known }
        let kind: Kind = item is EKReminder ? .reminder : .event
        counts[kind, default: 0] += 1
        let name = (kind == .reminder ? "R" : "E") + "\(counts[kind]!)"
        names[name] = id
        return name
    }

    func item(_ name: String) throws -> EKCalendarItem {
        guard let id = names[name.uppercased()], let item = store.calendarItem(withIdentifier: id) else {
            throw Trouble("there is no \(name); look it up with agenda! first")
        }
        return item
    }

    // Adding

    func remind(_ title: String, on due: String, notes: String, list: String) async throws -> String {
        try await allow(.reminder)
        let title = try Self.named(title), date = due.isEmpty ? nil : try AgendaDate(due)
        if let twin = await reminders(nil).first(where: { !$0.isCompleted && Self.same($0.title, title) && AgendaDate.same($0.dueDateComponents, date) }) {
            return "Nothing added, there is one like it already: \(describe(twin))"
        }
        let new = EKReminder(eventStore: store)
        new.title = title
        new.calendar = try calendar(list, for: .reminder)
        if !notes.isEmpty { new.notes = notes }
        set(date, on: new)
        try store.save(new, commit: true)
        return "Saved: \(describe(new))"
    }

    func event(_ title: String, from start: String, to end: String, notes: String, list: String) async throws -> String {
        try await allow(.event)
        let title = try Self.named(title), start = try AgendaDate(start), end = end.isEmpty ? nil : try AgendaDate(end, onDayOf: start)
        let new = EKEvent(eventStore: store)
        new.title = title
        new.calendar = try calendar(list, for: .event)
        if !notes.isEmpty { new.notes = notes }
        try set(start, end, on: new)
        let day = Calendar.current.startOfDay(for: new.startDate)
        let twins = store.events(matching: store.predicateForEvents(withStart: day, end: day.addingTimeInterval(86400), calendars: nil))
        if let twin = twins.first(where: { Self.same($0.title, title) && $0.startDate == new.startDate }) { return "Nothing added, there is one like it already: \(describe(twin))" }
        try store.save(new, span: .thisEvent, commit: true)
        return "Saved: \(describe(new))" + clash(new, among: twins)
    }

    // Changing

    func change(_ name: String, _ field: String, to value: String) async throws -> String {
        try await allow(name.uppercased().hasPrefix("R") ? .reminder : .event)
        let item = try item(name)
        switch field.lowercased() {
        case "title": item.title = try Self.named(value)
        case "notes": item.notes = value.isEmpty ? nil : value
        case "date", "start", "time":
            if let reminder = item as? EKReminder { set(value.isEmpty ? nil : try AgendaDate(value, keepingTimeOf: reminder.dueDateComponents), on: reminder) }
            if let event = item as? EKEvent {
                let long = event.endDate.timeIntervalSince(event.startDate), start = try AgendaDate(value, keepingTimeOf: event)
                try set(start, nil, on: event)
                if start.hasTime, long > 0 { event.endDate = event.startDate.addingTimeInterval(long) }
            }
        case "end":
            guard let event = item as? EKEvent else { throw Trouble("a reminder has no end") }
            try set(AgendaDate(event), AgendaDate(value, onDayOf: AgendaDate(event)), on: event)
        case "list", "calendar": item.calendar = try calendar(value, for: item is EKReminder ? .reminder : .event)
        case "place", "location": item.location = value
        case "repeat": item.recurrenceRules = try Self.rule(value).map { [$0] }
        case "done", "completed":
            guard let reminder = item as? EKReminder else { throw Trouble("only a reminder can be done") }
            reminder.isCompleted = !["no", "false", "0"].contains(value.lowercased())
        default: throw Trouble("there is no field \(field); take title, date, end, notes, list, place, repeat or done")
        }
        try save(item)
        return "Changed: \(describe(item))"
    }

    func title(of name: String) throws -> String { try item(name).title ?? "" }

    func remove(_ name: String) throws -> String {
        let item = try item(name), was = describe(item)
        if let reminder = item as? EKReminder { try store.remove(reminder, commit: true) }
        if let event = item as? EKEvent { try store.remove(event, span: .thisEvent, commit: true) }
        return "Deleted: \(was)"
    }

    private func save(_ item: EKCalendarItem) throws {
        if let reminder = item as? EKReminder { try store.save(reminder, commit: true) }
        if let event = item as? EKEvent { try store.save(event, span: .thisEvent, commit: true) }
    }

    private func set(_ date: AgendaDate?, on reminder: EKReminder) {
        reminder.dueDateComponents = date?.parts
        reminder.alarms?.forEach(reminder.removeAlarm)
        // Without an alarm a reminder with a time stays silent.
        if let date, date.hasTime { reminder.addAlarm(EKAlarm(absoluteDate: date.date)) }
    }

    private func set(_ start: AgendaDate, _ end: AgendaDate?, on event: EKEvent) throws {
        event.isAllDay = !start.hasTime
        event.startDate = start.date
        event.endDate = end?.date ?? (start.hasTime ? start.date.addingTimeInterval(3600) : start.date)
        guard event.endDate >= event.startDate else { throw Trouble("the end is before the start") }
    }

    /// The one that was named, or the user's usual one.
    private func calendar(_ name: String, for kind: Kind) throws -> EKCalendar {
        let entity: EKEntityType = kind == .reminder ? .reminder : .event
        let all = store.calendars(for: entity).filter(\.allowsContentModifications)
        if name.isEmpty {
            guard let usual = (kind == .reminder ? store.defaultCalendarForNewReminders() : store.defaultCalendarForNewEvents) ?? all.first else { throw Trouble("there is no list to put it in") }
            return usual
        }
        let found = all.filter { Self.same($0.title, name) }
        guard found.count == 1 else { throw Trouble((found.isEmpty ? "there is no list called \(name)" : "there are several lists called \(name)") + "; there are \(all.map(\.title).joined(separator: ", "))") }
        return found[0]
    }

    // Looking up

    func find(_ words: String, from: String, to: String) async throws -> String {
        var found: [String] = [], refused: [String] = []
        let wanted = Spelling.words(words), start = from.isEmpty ? nil : try AgendaDate(from), end = to.isEmpty ? start : try AgendaDate(to)
        let first = start?.date ?? .now.addingTimeInterval(-7 * 86400), last = (end?.date ?? .now.addingTimeInterval(120 * 86400)).addingTimeInterval(end?.hasTime == true ? 0 : 86400)
        func fits(_ item: EKCalendarItem) -> Bool {
            let has = Spelling.words(item.title ?? "") + Spelling.words(item.notes ?? "")
            return wanted.allSatisfy { word in has.contains { $0.hasPrefix(word) } }
        }
        do {
            try await allow(.reminder)
            for reminder in await reminders(nil) where !reminder.isCompleted && fits(reminder) {
                let due = reminder.dueDateComponents.flatMap(Calendar.current.date)
                if start != nil, due.map({ $0 >= first && $0 < last }) != true { continue }
                found.append(describe(reminder))
            }
        } catch let trouble as Trouble { refused.append(trouble.words) }
        do {
            try await allow(.event)
            found += store.events(matching: store.predicateForEvents(withStart: first, end: last, calendars: nil)).filter(fits).map(describe)
        } catch let trouble as Trouble { refused.append(trouble.words) }
        if found.isEmpty { return refused.isEmpty ? "Nothing found." : refused.joined(separator: " ") }
        return "Found: " + found.prefix(15).joined(separator: "; ") + (found.count > 15 ? "; and \(found.count - 15) more" : "")
    }

    private func reminders(_ calendars: [EKCalendar]?) async -> [EKReminder] {
        nonisolated(unsafe) let wanted = store.predicateForReminders(in: calendars)
        return await withCheckedContinuation { waiting in
            store.fetchReminders(matching: wanted) { found in
                nonisolated(unsafe) let found = found ?? []
                waiting.resume(returning: found)
            }
        }
    }

    // In words

    private func describe(_ item: EKCalendarItem) -> String {
        var parts = ["\(item is EKReminder ? "reminder" : "event") \(name(item)) “\(item.title ?? "")”"]
        if let reminder = item as? EKReminder {
            parts.append(reminder.dueDateComponents.map { "due \(AgendaDate($0).words)" } ?? "without a date")
            if reminder.isCompleted { parts.append("done") }
        }
        if let event = item as? EKEvent { parts.append(AgendaDate(event).words + (event.isAllDay ? ", all day" : " to \(event.endDate.formatted(date: .omitted, time: .shortened))")) }
        if let notes = item.notes, !notes.isEmpty { parts.append("notes “\(notes.prefix(120))”") }
        if item.hasRecurrenceRules { parts.append("repeats") }
        if let list = item.calendar?.title { parts.append("in \(list)") }
        return parts.joined(separator: ", ")
    }

    private func clash(_ new: EKEvent, among others: [EKEvent]) -> String {
        guard !new.isAllDay, let other = others.first(where: { !$0.isAllDay && $0.startDate < new.endDate && $0.endDate > new.startDate }) else { return "" }
        return ". At the same time there is “\(other.title ?? "")”; tell the user"
    }

    private static func named(_ title: String) throws -> String {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.isEmpty { throw Trouble("it needs a title") }
        return title
    }

    private static func same(_ one: String?, _ other: String) -> Bool { Spelling.words(one ?? "") == Spelling.words(other) }

    private static func rule(_ often: String) throws -> EKRecurrenceRule? {
        let ways: [String: EKRecurrenceFrequency] = ["daily": .daily, "weekly": .weekly, "monthly": .monthly, "yearly": .yearly]
        if ["", "never", "no", "none"].contains(often.lowercased()) { return nil }
        guard let way = ways[often.lowercased()] else { throw Trouble("repeat takes daily, weekly, monthly, yearly or never") }
        return EKRecurrenceRule(recurrenceWith: way, interval: 1, end: nil)
    }
}
