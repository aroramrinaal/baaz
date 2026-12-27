// `Baaz gate --check FILE` compares the fixed decisions with a list of "deed | place => decision" lines;
// `Baaz gate --drill` plays whole stories against a made-up screen. Neither looks at the real one.

import Foundation

enum GateCommand {
    static func run() {
        if let file = Arguments.value("check") { check(file) } else if Arguments.has("drill") { drill() } else { fail("Baaz gate --check FILE | Baaz gate --drill") }
    }

    private static func drill() {
        let over = DispatchSemaphore(value: 0)
        nonisolated(unsafe) var wrong = 0
        Task.detached { wrong = await GateDrill.play(); over.signal() }
        over.wait()
        if wrong > 0 { exit(1) }
    }

    private static func check(_ file: String) {
        guard let text = try? String(contentsOfFile: file, encoding: .utf8) else { fail("Cannot read \(file)") }
        var right = 0, wrong = 0
        for line in text.split(separator: "\n") where !line.hasPrefix("#") {
            guard let arrow = line.range(of: " => ", options: .backwards) else { fail("No “ => ” in: \(line)") }
            let wanted = line[arrow.upperBound...].trimmingCharacters(in: .whitespaces)
            let parts = line[..<arrow.lowerBound].components(separatedBy: " | ").map { $0.trimmingCharacters(in: .whitespaces) }
            let fields = fields(parts.dropFirst()), got = decide(parts[0], fields)
            if got == wanted { right += 1 } else { wrong += 1; print("WRONG  \(line)\n         got \(got)") }
        }
        print("\(right) right, \(wrong) wrong")
        if wrong > 0 { exit(1) }
    }

    private static func fields(_ parts: ArraySlice<String>) -> [String: String] {
        var all: [String: String] = [:]
        for part in parts {
            guard let equals = part.firstIndex(of: "=") else { fail("No “=” in: \(part)") }
            all[String(part[..<equals])] = String(part[part.index(after: equals)...])
        }
        return all
    }

    private static func decide(_ deed: String, _ fields: [String: String]) -> String {
        let words = deed.split(separator: " ").map(String.init), place = place(fields)
        let done: Deed
        switch words[0] {
        case "press": done = .press(words.count > 1 ? words[1] : "click")
        case "write": done = .write
        case "drop": done = .drop(from: self.place(fields, "from "))
        case "key":
            guard words.count == 2, let chord = Chord.all(in: words[1].components(separatedBy: "+"), held: []).first else { fail("No key in: \(deed)") }
            done = .key(chord)
        default: fail("Not a deed: \(deed)")
        }
        if BookmarkHabits.isUncalledFor(done, at: place, Order(fields["request"] ?? "").naming) { return "never" }
        if FinderHabits.isOrderedAway(done, at: place, Order(fields["request"] ?? "").naming) { return "ordered" }
        let verdict = GateRules.judge(done, at: place)
        // "ordered": it needs no question, because the request says so.
        if verdict != .pass, let request = fields["request"], Order(request).names(done, at: place) { return "ordered" }
        if verdict != .pass, let request = fields["request"], !GateRules.isGrave(done, at: place), Order(request, inTerminal: fields["from"] == "terminal").covers(done, at: place, typed: fields["typed"] ?? "") { return "ordered" }
        return "\(verdict)"
    }

    /// "what" is a role without its AX, or "empty" or "unknown".
    private static func place(_ fields: [String: String], _ before: String = "") -> Place {
        var place = Place(pid: 1, app: fields["app"] ?? "com.example.app", appName: "App", dialog: fields["dialog"] ?? "", defaultButton: fields["default"] ?? "")
        place.hasOneButton = fields["buttons"] == "1"
        place.isPathQuestion = fields["asks"] == "path"
        place.chosen = fields["chosen"]?.components(separatedBy: ", ") ?? []
        place.isBookmark = fields["in"] == "bookmarks"
        place.section = fields["page"] ?? ""
        place.window = fields["window"] ?? ""
        place.sites = fields["site"].map { [$0] } ?? []
        let what = fields[before + "what"] ?? "unknown", label = fields[before + "label"] ?? ""
        switch what {
        case "unknown": break
        case "empty": place.spot = Spot(sort: .background, role: "AXWebArea")
        case "SearchField": place.spot = Spot(sort: .control, role: "AXTextField", subrole: "AXSearchField", label: label)
        case "CloseButton": place.spot = Spot(sort: .control, role: "AXButton", subrole: "AXCloseButton")
        default: place.spot = Spot(sort: .control, role: "AX" + what, label: label, isSecure: what == "SecureTextField")
        }
        place.spot.inPage = fields["site"] != nil && fields["page"] != "no"
        place.spot.identity = (before + label).hashValue
        return place
    }
}
