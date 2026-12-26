// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// The names a RIL event may use for keys: modifiers, key codes, typed characters, and the user's layout.
// Modifiers go down and up as events, or macOS keeps them held; layout is main-thread only.

import AppKit
import Carbon.HIToolbox

enum KeyMap {
    static let modifiers: [String: CGEventFlags] = ["ctrl": .maskControl, "control": .maskControl, "control_l": .maskControl, "shift": .maskShift, "shift_l": .maskShift, "alt": .maskAlternate, "alt_l": .maskAlternate, "option": .maskAlternate, "cmd": .maskCommand, "command": .maskCommand, "super": .maskCommand, "super_l": .maskCommand, "win": .maskCommand, "meta": .maskCommand, "fn": .maskSecondaryFn]
    static let codes: [String: CGKeyCode] = ["return": 36, "enter": 36, "kp_enter": 76, "tab": 48, "space": 49, "backspace": 51, "delete": 117, "forwarddelete": 117, "escape": 53, "esc": 53, "left": 123, "right": 124, "down": 125, "up": 126, "home": 115, "end": 119, "page_up": 116, "pageup": 116, "page_down": 121, "pagedown": 121, "f1": 122, "f2": 120, "f3": 99, "f4": 118, "f5": 96, "f6": 97, "f7": 98, "f8": 100, "f9": 101, "f10": 109, "f11": 103, "f12": 111, "f13": 105, "f14": 107, "f15": 113, "f16": 106, "f17": 64, "f18": 79, "f19": 80]
    static let names: [String: String] = ["minus": "-", "hyphen": "-", "plus": "+", "equal": "=", "equals": "=", "underscore": "_", "period": ".", "dot": ".", "comma": ",", "slash": "/", "backslash": "\\", "semicolon": ";", "colon": ":", "apostrophe": "'", "quote": "'", "quotedbl": "\"", "grave": "`", "backtick": "`", "asciitilde": "~", "tilde": "~", "bracketleft": "[", "bracketright": "]", "braceleft": "{", "braceright": "}", "parenleft": "(", "parenright": ")", "asterisk": "*", "ampersand": "&", "percent": "%", "dollar": "$", "numbersign": "#", "at": "@", "exclam": "!", "question": "?", "less": "<", "greater": ">", "bar": "|", "pipe": "|", "asciicircum": "^"]
    static let modifierKeys: [(CGEventFlags, CGKeyCode)] = [(.maskControl, 59), (.maskAlternate, 58), (.maskShift, 56), (.maskCommand, 55), (.maskSecondaryFn, 63)]
    static func character(_ key: String) -> (CGKeyCode, Bool)? { let s = names[key.lowercased()] ?? key; layoutLock.lock(); defer { layoutLock.unlock() }; return s.count == 1 ? layout[s] ?? layout[s.lowercased()].map { ($0.0, true) } : nil }
    nonisolated(unsafe) private static var layout: [String: (CGKeyCode, Bool)] = [:]
    private static let layoutLock = NSLock()
    @MainActor static func readLayout(watch: Bool = true) {
        var t: [String: (CGKeyCode, Bool)] = [:]
        if let src = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(), let p = TISGetInputSourceProperty(src, kTISPropertyUnicodeKeyLayoutData) {
            let d = Unmanaged<CFData>.fromOpaque(p).takeUnretainedValue() as Data, kind = UInt32(LMGetKbdType())
            d.withUnsafeBytes { b in let l = b.bindMemory(to: UCKeyboardLayout.self).baseAddress!
                for shift in [false, true] { for k in 0..<UInt16(51) { var dead: UInt32 = 0, n = 0, c = [UniChar](repeating: 0, count: 4)
                    if UCKeyTranslate(l, k, UInt16(kUCKeyActionDown), shift ? 2 : 0, kind, OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, 4, &n, &c) == noErr, n == 1 { let s = String(utf16CodeUnits: c, count: 1); if t[s] == nil { t[s] = (k, shift) } } } } }
        }
        layoutLock.lock(); layout = t; layoutLock.unlock()
        if watch { DistributedNotificationCenter.default().addObserver(forName: .init(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil, queue: .main) { _ in MainActor.assumeIsolated { readLayout(watch: false) } } }
    }
}
