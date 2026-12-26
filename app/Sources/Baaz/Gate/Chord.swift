// One key with what is held down with it, under one name each: enter is return, command is cmd.
// ⌃M and ⌃J are Return under another name.

import Foundation

struct Chord: Equatable {
    var held: Set<String>
    var key: String

    init(_ key: String, held: Set<String> = []) {
        var key = Self.names[key.lowercased()] ?? key, held = held
        if key.count == 1, key != key.lowercased() { key = key.lowercased(); held.insert("shift") }
        if held == ["ctrl"], key == "m" || key == "j" { key = "return"; held = [] }
        self.key = key
        self.held = held
    }

    /// The hands press every plain key of a list together with every modifier in it.
    static func all(in keys: [String], held: Set<String>) -> [Chord] {
        let held = held.union(keys.compactMap(modifier))
        return keys.filter { modifier($0) == nil }.map { Chord($0, held: held) }
    }

    static func modifier(_ key: String) -> String? {
        guard let flag = KeyMap.modifiers[key.lowercased()] else { return nil }
        switch flag {
        case .maskCommand: return "cmd"
        case .maskControl: return "ctrl"
        case .maskAlternate: return "alt"
        case .maskShift: return "shift"
        default: return "fn"
        }
    }

    /// Modifiers first, as Narrator and Risky read them.
    var keys: [String] { ["ctrl", "alt", "shift", "cmd", "fn"].filter(held.contains) + [key] }

    /// Without ⌘, ⌃ or ⌥ it writes a letter wherever there is a field.
    var writes: Bool { key.count == 1 && held.isDisjoint(with: ["cmd", "ctrl", "alt"]) }

    private static let names = ["enter": "return", "kp_enter": "return", "esc": "escape", "forwarddelete": "delete", "pageup": "page_up", "pagedown": "page_down"]
        .merging(KeyMap.names) { mine, _ in mine }
}
