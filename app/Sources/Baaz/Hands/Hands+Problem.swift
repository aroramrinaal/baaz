// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// What is wrong with a step, in words the user can act on; nil when the hands can carry it out.
// The words name what was written and what the event takes, so the brain can put it right.

import AppKit

extension Hands {
    static func problem(_ s: Step) -> String? {
        if case .bad(let t) = s { return "\(t) is not a RIL event" }
        guard case .event(let n, let a, let held) = s else { return nil }
        func numbers(_ k: ClosedRange<Int>, _ what: String) -> String? { k.contains(a.count) && a.allSatisfy { Double($0).map { $0.isFinite && abs($0) < 1e5 } ?? false } ? nil : "\(n)!\(a.joined(separator: ",")) is not valid" + (a.first { Double($0).map { !$0.isFinite || abs($0) >= 1e5 } ?? true }.map { ": \"\($0)\" is not a number" } ?? "") + ", \(n) takes \(what)" }
        if let h = held.first(where: { KeyMap.modifiers[$0.lowercased()] == nil }) { return "\(h) is not a key that can be held" }
        switch n {
        case "click", "right": return a.isEmpty ? nil : numbers(2...2, "X,Y")
        case "middle", "double", "triple", "move": return numbers(2...2, "X,Y")
        case "drag": return numbers(4...4, "X1,Y1,X2,Y2")
        case "scroll": return a.count == 1 || a.count == 3 ? numbers(1...3, "N or N,X,Y") : "scroll takes N or N,X,Y"
        case "key": return a.isEmpty ? "key needs the name of a key" : a.first { KeyMap.modifiers[$0.lowercased()] == nil && KeyMap.codes[$0.lowercased()] == nil && KeyMap.character($0) == nil }.map { "there is no key \($0)" }
        case "keydown": return a.isEmpty ? "keydown needs the name of a key" : a.first { KeyMap.modifiers[$0.lowercased()] == nil && KeyMap.codes[$0.lowercased()] == nil && KeyMap.character($0) == nil }.map { "there is no key \($0)" }
        case "keyup": return a.first { KeyMap.modifiers[$0.lowercased()] == nil && KeyMap.codes[$0.lowercased()] == nil && KeyMap.character($0) == nil }.map { "there is no key \($0)" }
        case "mousedown", "mouseup": return a.isEmpty ? nil : numbers(2...2, "X,Y")
        case "point": return numbers(2...2, "X,Y")
        case "note": return a.count == 3 && Double(a[0]) != nil && Double(a[1]) != nil ? nil : "note takes X,Y,\"text\""
        case "mark", "arrow": return numbers(4...4, "X1,Y1,X2,Y2")
        case "open": return a.count == 1 ? nil : "open takes the name of an app or a web address, in quotes"
        case _ where AgendaStep.names.contains(n): return AgendaStep.problem(n, a)
        case "menu": return a.count == 1 ? nil : "menu takes a path in quotes, such as \"File > New\""
        case _ where Session.wholeSteps.contains(n): return nil  // Session looks at it with its number still there
        case "fill": return a.count == 2 ? nil : "fill takes #N,\"text\""
        case "type", "answer", "pause", "noop", "done", "fail", "clear": return nil
        default: return "there is no event \(n)"
        }
    }
}
