// The keys the hands press: what is held down, the flags that go with it, and the autorepeat while held.
// Modifiers go down and up as events, or macOS keeps them held; the autorepeat runs on the hands' queue.

import AppKit
import Carbon.HIToolbox

final class Keyboard {
    private let poster: EventPoster
    private let q: DispatchQueue
    private var heldKeys: [(String, CGKeyCode)] = []
    private(set) var heldFlags: CGEventFlags = []
    private var repeating: DispatchSourceTimer?

    init(_ poster: EventPoster, queue: DispatchQueue) { self.poster = poster; self.q = queue }

    func type(_ t: String) {
        for line in t.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            if line.offset > 0 { tap(CGKeyCode(kVK_Return), []) }
            var u = Array(line.element.utf16)[...]
            while !u.isEmpty { var n = min(20, u.count); if n < u.count, UTF16.isLeadSurrogate(u[u.startIndex + n - 1]) { n -= 1 }; let c = Array(u.prefix(n)); u = u.dropFirst(n)
                for down in [true, false] { let e = CGEvent(keyboardEventSource: poster.src, virtualKey: 0, keyDown: down); e?.flags = []; if down { e?.keyboardSetUnicodeString(stringLength: c.count, unicodeString: c) }; poster.post(e) }; poster.gap(1) }
        }
    }
    private func keyCode(_ x: String) -> CGKeyCode? { KeyMap.codes[x.lowercased()] ?? KeyMap.character(x)?.0 }
    private func modifierDown(_ m: CGEventFlags, _ down: Bool) {
        guard let k = KeyMap.modifierKeys.first(where: { $0.0 == m })?.1 else { return }; if down { heldFlags.insert(m) } else { heldFlags.remove(m) }
        let e = CGEvent(keyboardEventSource: poster.src, virtualKey: k, keyDown: down); e?.type = .flagsChanged; e?.flags = heldFlags; poster.post(e)
    }
    func keyDown(_ a: [String]) {
        for x in a {
            if let m = KeyMap.modifiers[x.lowercased()] { if !heldFlags.contains(m) { modifierDown(m, true) }; continue }
            guard let c = keyCode(x), !heldKeys.contains(where: { $0.1 == c }) else { continue }
            let e = CGEvent(keyboardEventSource: poster.src, virtualKey: c, keyDown: true); e?.flags = heldFlags; poster.post(e); heldKeys.append((x.lowercased(), c))
        }
        autorepeat()
    }
    func keyUp(_ a: [String]) {
        let all = a.isEmpty, codes = a.compactMap { KeyMap.modifiers[$0.lowercased()] == nil ? keyCode($0) : nil }, mods = a.compactMap { KeyMap.modifiers[$0.lowercased()] }
        for (_, c) in heldKeys.reversed() where all || codes.contains(c) { let e = CGEvent(keyboardEventSource: poster.src, virtualKey: c, keyDown: false); e?.flags = heldFlags; poster.post(e) }
        heldKeys.removeAll { all || codes.contains($0.1) }
        for (m, _) in KeyMap.modifierKeys.reversed() where heldFlags.contains(m) && (all || mods.contains(m)) { modifierDown(m, false) }
        autorepeat()
    }
    private func autorepeat() {
        repeating?.cancel(); repeating = nil; guard let c = heldKeys.last?.1 else { return }
        let t = DispatchSource.makeTimerSource(queue: q); t.schedule(deadline: .now() + .milliseconds(300), repeating: .milliseconds(33))
        t.setEventHandler { [weak self] in guard let self else { return }; let e = CGEvent(keyboardEventSource: self.poster.src, virtualKey: c, keyDown: true); e?.flags = self.heldFlags; e?.setIntegerValueField(.keyboardEventAutorepeat, value: 1); self.poster.post(e) }
        t.resume(); repeating = t
    }
    private func tap(_ k: CGKeyCode, _ f: CGEventFlags) { hold(f) { for down in [true, false] { let e = CGEvent(keyboardEventSource: poster.src, virtualKey: k, keyDown: down); e?.flags = f; poster.post(e); if down { poster.gap(4) } } } }
    func hold(_ f: CGEventFlags, _ body: () -> Void) {
        let m = KeyMap.modifierKeys.filter { f.contains($0.0) && !heldFlags.contains($0.0) }; var now = heldFlags
        for (g, k) in m { now.insert(g); let e = CGEvent(keyboardEventSource: poster.src, virtualKey: k, keyDown: true); e?.type = .flagsChanged; e?.flags = now; poster.post(e) }
        if !m.isEmpty { poster.gap(1) }; body()
        for (g, k) in m.reversed() { now.remove(g); let e = CGEvent(keyboardEventSource: poster.src, virtualKey: k, keyDown: false); e?.type = .flagsChanged; e?.flags = now; poster.post(e) }
    }
    func flags(_ k: [String]) -> CGEventFlags { var f: CGEventFlags = []; for x in k { if let m = KeyMap.modifiers[x.lowercased()] { f.insert(m) } }; return f }
    func press(_ k: [String]) {
        let f = flags(k).union(heldFlags); let plain = k.filter { KeyMap.modifiers[$0.lowercased()] == nil }
        for x in plain { if let c = KeyMap.codes[x.lowercased()] { tap(c, f) } else if let (c, shift) = KeyMap.character(x) { tap(c, shift ? f.union(.maskShift) : f) } else { type(x) } }
    }
}
