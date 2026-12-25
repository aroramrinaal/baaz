// RIL, read while the model writes it: every event as soon as it is complete, at > or ».
// Typed text is handed out as it arrives; Step carries an event's name, arguments and held keys.

import Foundation

enum Step: Equatable {
    case event(String, [String], [String])
    case text(String)
    case bad(String)
}

struct RilReader {
    private enum At { case outside, name, args, quoted, typed, after, broken }
    private var at = At.outside, name = "", args: [String] = [], word = "", keys: [String] = [], inKeys = false, escape = "", out: [Step] = [], run = ""

    mutating func feed(_ s: Substring) -> [Step] {
        out = []
        for c in s { take(c) }
        if !run.isEmpty { out.append(.text(run)); run = "" }
        return out
    }
    private mutating func endWord() { let w = word.trimmingCharacters(in: .whitespaces); word = ""; if !w.isEmpty { if inKeys { keys.append(w) } else { args.append(w) } } }
    private mutating func endEvent() {
        endWord(); let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if at != .after && !n.isEmpty { out.append(.event(n, args, keys)) }
        name = ""; args = []; keys = []; inKeys = false
    }
    private mutating func inString(_ c: Character) -> (String?, Bool) {
        if escape.isEmpty { if c == "\\" { escape = "\\"; return (nil, false) }; return c == "\"" ? (nil, true) : (String(c), false) }
        escape.append(c)
        if escape.count == 2 { switch c { case "n": escape = ""; return ("\n", false); case "t": escape = ""; return ("\t", false); case "r": escape = ""; return ("\r", false); case "u": return (nil, false); default: escape = ""; return (String(c), false) } }
        if escape.count == 6 { let v = UInt32(escape.dropFirst(2), radix: 16); escape = ""; return (v.flatMap(Unicode.Scalar.init).map { String(Character($0)) } ?? "", false) }
        return (nil, false)
    }
    private mutating func take(_ c: Character) {
        switch at {
        case .outside: if c == "«" { at = .name }
        case .name:
            if c == "!" { at = .args; name = name.trimmingCharacters(in: .whitespacesAndNewlines) }
            else if c == "»" { if !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { out.append(.bad(name)) }; name = ""; at = .outside }
            else if c.isLetter || c == "_" || c.isWhitespace { name.append(c) } else { fail(c) }
        case .args:
            if c == "\"" { if name == "type" { at = .typed } else { at = .quoted; word = "" } }
            else if c == "," { endWord() } else if c == "(" { endWord(); inKeys = true } else if c == ")" { endWord(); inKeys = false }
            else if c == ">" { endEvent(); at = .name } else if c == "»" { endEvent(); at = .outside } else { word.append(c) }
        case .quoted: let (s, done) = inString(c); if let s { word += s }; if done { if inKeys { keys.append(word) } else { args.append(word) }; word = ""; at = .args }
        case .typed: let (s, done) = inString(c); if let s { run += s }; if done { if !run.isEmpty { out.append(.text(run)); run = "" }; at = .after }
        case .after: if c == ">" { endEvent(); at = .name } else if c == "»" { endEvent(); at = .outside } else if !c.isWhitespace { fail(c) }
        case .broken: if c == "»" { at = .outside }
        }
    }
    private mutating func fail(_ c: Character) { out.append(.bad("\(name)\(c)")); name = ""; args = []; keys = []; word = ""; inKeys = false; at = c == "»" ? .outside : .broken }
}
