// The controls the brain may choose from, the likely ones first. The brain sees what each is called,
// what it is and roughly where; never what is written in a field.

import Foundation

struct Shortlist {
    static let most = 40
    let controls: [Control]
    let places: [String]

    init(_ scene: Scene, for target: Target, exact: [Control]) {
        let wanted = Set(ControlMatch.key(target.full).split(separator: " ").map(String.init)).flatMap { [$0] + (Self.meanings[$0] ?? []) }
        let ranked = scene.controls.enumerated().map { place, control -> (score: Int, place: Int, control: Control) in
            let words = Set(ControlMatch.key(control.label).split(separator: " ").map(String.init))
            var score = 0
            for word in Set(wanted) {
                if words.contains(word) { score += 10 } else if word.count > 3, words.contains(where: { $0.count > 3 && ($0.hasPrefix(word) || word.hasPrefix($0)) }) { score += 4 }
            }
            if let kind = target.kind, control.fits(kind) { score += 3 }
            if control.kind == "button" { score += 1 }
            if exact.contains(where: { CFEqual($0.element, control.element) }) { score += 100 }
            return (score, place, control)
        }
        controls = ranked.sorted { ($1.score, $0.place) < ($0.score, $1.place) }.prefix(Self.most).map(\.control)
        places = controls.map { Self.place(of: $0, in: scene.window) }
    }

    /// "top left": enough to tell two buttons of one name apart.
    private static func place(of control: Control, in window: CGRect) -> String {
        guard control.role != "AXMenuBarItem" else { return "menu bar" }
        guard window.width > 1, window.height > 1, !window.isInfinite else { return "" }
        let x = (control.center.x - window.minX) / window.width, y = (control.center.y - window.minY) / window.height
        return (y < 0.34 ? "top" : y < 0.67 ? "middle" : "bottom") + " " + (x < 0.34 ? "left" : x < 0.67 ? "centre" : "right")
    }

    /// What Hindi names of buttons usually stand for. It only decides the order, never the choice.
    private static let meanings: [String: [String]] = {
        var all: [String: [String]] = [:]
        for (english, words) in [
            "send": "bhejo bhejne bhejna भेजो भेजें भेजने भेजना", "delete": "hatao mitao हटाओ हटाएं मिटाओ मिटाएं", "search": "khojo dhoondo खोजो खोजें खोज",
            "close": "band बंद", "open": "kholo खोलो खोलें", "next": "agla aage अगला आगे", "back": "peeche wapas पीछे वापस", "cancel": "radd रद्द",
            "buy": "kharido खरीदो खरीदें", "pay": "bhugtan भुगतान", "reply": "jawab जवाब", "new": "naya नया नई", "write": "likho लिखो लिखें", "compose": "likho लिखें",
            "settings": "setting", "sign": "login", "log": "signin login",
        ] { for word in words.split(separator: " ") { all[Spelling.plain(String(word)), default: []].append(english) } }
        return all
    }()
}
