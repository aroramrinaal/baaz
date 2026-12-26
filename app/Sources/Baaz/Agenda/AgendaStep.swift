// The steps of the live loop that are about reminders and events:
// remind!"title","date","notes","list"   event!"title","start","end","notes","calendar"
// agenda!"words","from","to"   change!"R1","date","2027-01-05"   remove!"R1"
// What is not needed may be left out or empty.

import Foundation

enum AgendaStep {
    static let names: Set<String> = ["remind", "event", "agenda", "change", "remove"]

    static func problem(_ name: String, _ given: [String]) -> String? {
        switch name {
        case "remind": (1...4).contains(given.count) ? nil : "remind takes \"title\",\"date\",\"notes\",\"list\""
        case "event": (2...5).contains(given.count) ? nil : "event takes \"title\",\"start\",\"end\",\"notes\",\"calendar\""
        case "agenda": given.count <= 3 ? nil : "agenda takes \"words\",\"from\",\"to\""
        case "change": given.count == 3 ? nil : "change takes \"R1\",\"field\",\"value\""
        default: given.count == 1 ? nil : "remove takes the name of one, such as \"R1\""
        }
    }

    /// What came of it, for the model.
    static func carryOut(_ name: String, _ given: [String]) async throws -> String {
        func at(_ place: Int) -> String { given.indices.contains(place) ? given[place].trimmingCharacters(in: .whitespacesAndNewlines) : "" }
        let agenda = Agenda.shared
        do {
            switch name {
            case "remind": return try await agenda.remind(at(0), on: at(1), notes: at(2), list: at(3))
            case "event": return try await agenda.event(at(0), from: at(1), to: at(2), notes: at(3), list: at(4))
            case "change": return try await agenda.change(at(0), at(1), to: at(2))
            case "remove": return try await agenda.remove(at(0))
            default: return try await agenda.find(at(0), from: at(1), to: at(2))
            }
        } catch let trouble as Agenda.Trouble { throw trouble } catch { throw Agenda.Trouble(error.localizedDescription) }
    }

    /// The app in which the user can see it.
    static func app(_ name: String, _ given: [String]) -> String? {
        switch name {
        case "remind": "Reminders"
        case "event": "Calendar"
        case "change", "remove": given.first?.uppercased().hasPrefix("R") == true ? "Reminders" : "Calendar"
        default: nil
        }
    }
}
