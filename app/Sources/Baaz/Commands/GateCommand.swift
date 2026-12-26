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
            let got = "\(decide(parts[0], fields(parts.dropFirst())))"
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

    private static func decide(_ deed: String, _ fields: [String: String]) -> GateRules.Verdict {
        let words = deed.split(separator: " ").map(String.init), place = place(fields)
        switch words[0] {
        case "press": return GateRules.judge(.press("click"), at: place)
        case "write": return GateRules.judge(.write, at: place)
        case "drop": return GateRules.judge(.drop(from: self.place(fields, "from ")), at: place)
        case "key":
            guard words.count == 2, let chord = Chord.all(in: words[1].components(separatedBy: "+"), held: []).first else { fail("No key in: \(deed)") }
            return GateRules.judge(.key(chord), at: place)
        default: fail("Not a deed: \(deed)")
        }
    }

    /// "what" is a role without its AX, or "empty" or "unknown".
    private static func place(_ fields: [String: String], _ before: String = "") -> Place {
        var place = Place(pid: 1, app: fields["app"] ?? "com.example.app", appName: "App", dialog: fields["dialog"] ?? "", defaultButton: fields["default"] ?? "")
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
