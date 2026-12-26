// rename!#12,"new name": a file in Finder or on the desktop gets a new name in one step. By hand it is a
// click, Return, the name and Return, and a click at the wrong moment ends it without a word.

import AppKit
import ApplicationServices

enum Renaming {
    static func isFile(_ control: Control, in pid: pid_t) -> Bool {
        AppHabits.isFinder(NSRunningApplication(processIdentifier: control.owner ?? pid)?.bundleIdentifier ?? "")
    }

    /// Finder selects the part before the ending, so that is all there is to type, unless the ending changes.
    static func typed(_ new: String, for old: String) -> (text: String, isWhole: Bool) {
        let new = new.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
        let was = (old as NSString).pathExtension, now = (new as NSString).pathExtension
        guard !was.isEmpty, !was.contains(" ") else { return (new, true) }
        if now.lowercased() == was.lowercased() { return ((new as NSString).deletingPathExtension, false) }
        return (new, !now.isEmpty && !now.contains(" ") && now.count <= 5 && Int(now) == nil)
    }

    /// Whether Finder is waiting for a name now.
    static func isOpen() async -> Bool {
        for _ in 0..<15 {
            let isField = await Reach.shared.ask { () -> Bool in
                guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first,
                      let focused = AXRead.element(AXRead.value(AXRead.app(finder.processIdentifier), "AXFocusedUIElement")) else { return false }
                return Control.fields.contains(AXRead.text(AXRead.value(focused, "AXRole")) ?? "")
            }
            if isField { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    /// Whether that folder is what Finder's window shows now.
    static func isInside(_ folder: String) async -> Bool {
        for _ in 0..<30 {
            let title = await Reach.shared.ask { () -> String in
                guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else { return "" }
                return AXRead.window(of: AXRead.app(finder.processIdentifier)).flatMap { AXRead.text(AXRead.value($0, "AXTitle")) } ?? ""
            }
            if Spelling.key(title) == Spelling.key(folder) { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    /// Whether some file is called that now.
    static func exists(_ name: String, among place: String) async -> Bool {
        let key = Spelling.key(name)
        for _ in 0..<12 {
            let names = await Reach.shared.ask { () -> [String] in
                if place == DesktopReader.layer { return DesktopReader.read().map(\.label) }
                guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else { return [] }
                return ControlWalk.scene(of: finder.processIdentifier, detailed: true)?.controls.map(\.title) ?? []
            }
            if names.contains(where: { Spelling.key($0) == key || Spelling.key(($0 as NSString).deletingPathExtension) == key }) { return true }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return false
    }
}
