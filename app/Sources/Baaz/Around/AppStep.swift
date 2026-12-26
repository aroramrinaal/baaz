// The steps of the live loop that go straight to an app or a window, with no icon to hit:
// quit!"Warp"  hide!A3  close!"Preview"  minimize!"Notes"  window!"Notes","Shopping"
// An app is a name or its number among the running ones. What came of it goes back to the model in words.

import AppKit
import ApplicationServices

enum AppStep {
    static let names: Set<String> = ["quit", "hide", "close", "minimize", "window"]

    static func problem(_ name: String, _ given: [String]) -> String? {
        switch name {
        case "window": given.count == 2 ? nil : "window takes the app and words of the window's title: window!\"Notes\",\"Shopping\""
        case "close", "minimize": given.count <= 1 ? nil : "\(name) takes the name of one app"
        default: (1...20).contains(given.count) ? nil : "\(name) takes the names of apps, such as \"Notes\", or their numbers, such as A3"
        }
    }

    /// Several apps are quit or hidden in one step, one after the other. `mayQuit` is asked before each is quit.
    static func carryOut(_ name: String, _ given: [String], mayQuit: (String) async -> Bool) async -> Result {
        guard ["quit", "hide"].contains(name), given.count > 1 else { return await one(name, given, mayQuit) }
        var said: [String] = []
        for what in given where !Task.isCancelled {
            switch await one(name, [what], mayQuit) {
            case .told(let words): said.append(words)
            case .trouble(let why): said.append("Not done for \(what): \(why).")
            case .refused: return .refused
            }
        }
        return .told(said.joined(separator: " "))
    }

    private static func one(_ name: String, _ given: [String], _ mayQuit: (String) async -> Bool) async -> Result {
        let app: NSRunningApplication, called: String
        if let what = given.first, !what.isEmpty {
            switch await AppList.shared.find(what) {
            case .app(let found, let name): (app, called) = (found, name)
            case .notRunning(let other): return .told("\(other) is not running, so there is nothing to \(name).")
            case .unknown(let why): return .trouble(why)
            }
        } else {
            guard let front = NSWorkspace.shared.frontmostApplication, front.processIdentifier != getpid() else { return .trouble("name the app") }
            (app, called) = (front, front.localizedName ?? "the app")
        }
        switch name {
        case "quit":
            guard !AppHabits.isFinder(app.bundleIdentifier ?? "") else { return .trouble("Finder always runs; close! closes its window") }
            guard await mayQuit(called) else { return .refused }
            return await quit(app, called)
        case "hide": return await hide(app, called)
        case "close": return await onWindow(of: app, called, "AXCloseButton", did: "closed")
        case "minimize": return await onWindow(of: app, called, "AXMinimizeButton", did: "minimized")
        default: return await raise(given[1], of: app, called)
        }
    }

    enum Result { case told(String), trouble(String), refused }

    /// An app with unsaved work asks by itself, and then it is still there.
    private static func quit(_ app: NSRunningApplication, _ name: String) async -> Result {
        app.terminate()
        for _ in 0..<50 where !app.isTerminated && !Task.isCancelled { try? await Task.sleep(for: .milliseconds(50)) }
        if app.isTerminated { return .told("\(name) has quit.") }
        app.activate()
        return .told("\(name) was asked to quit but is still running; it may be asking something, so look at its window.")
    }

    private static func hide(_ app: NSRunningApplication, _ name: String) async -> Result {
        app.hide()
        for _ in 0..<20 where !app.isHidden { try? await Task.sleep(for: .milliseconds(50)) }
        return app.isHidden ? .told("\(name) is hidden.") : .trouble("\(name) did not hide")
    }

    private static func onWindow(of app: NSRunningApplication, _ name: String, _ button: String, did: String) async -> Result {
        let pid = app.processIdentifier
        let before = await Reach.shared.ask { windows(of: pid).count }
        guard before > 0 else { return .told("\(name) has no open window.") }
        let title: String? = await Reach.shared.ask {
            guard let window = AXRead.window(of: AXRead.app(pid)), let press = AXRead.element(AXRead.value(window, button)) else { return nil }
            let answer = AXUIElementPerformAction(press, "AXPress" as CFString)
            return answer == .success || answer == .cannotComplete ? AXRead.text(AXRead.value(window, "AXTitle")) ?? "" : nil
        }
        guard let title else { return .trouble("that window of \(name) cannot be \(did) this way") }
        try? await Task.sleep(for: .milliseconds(350))
        let after = await Reach.shared.ask { windows(of: pid).count }
        let which = title.isEmpty ? "the window" : "the window \(quoted(title))"
        if button == "AXCloseButton", !app.isTerminated, after >= before { return .told("\(name) was asked to close \(which), but it is still open; it may be asking something, so look at it.") }
        let rest = app.isTerminated ? " \(name) has quit with it." : button == "AXCloseButton" ? " \(name) is still running, with \(after) open window\(after == 1 ? "" : "s")." : ""
        return .told("\(which) of \(name) is \(did).\(rest)")
    }

    /// Also one that is minimized. Without a match it says which there are.
    private static func raise(_ words: String, of app: NSRunningApplication, _ name: String) async -> Result {
        let pid = app.processIdentifier, wanted = Spelling.key(words)
        let found: (title: String?, all: [String]) = await Reach.shared.ask {
            let all = windows(of: pid).map { ($0, AXRead.text(AXRead.value($0, "AXTitle")) ?? "") }
            let fitting = all.filter { Spelling.key($0.1) == wanted }.first ?? all.filter { Spelling.key($0.1).contains(wanted) }.first
            guard let (window, title) = fitting else { return (nil, all.map(\.1)) }
            AXUIElementSetAttributeValue(window, "AXMinimized" as CFString, kCFBooleanFalse)
            AXUIElementPerformAction(window, "AXRaise" as CFString)
            AXUIElementSetAttributeValue(window, "AXMain" as CFString, kCFBooleanTrue)
            return (title, [])
        }
        guard let title = found.title else {
            return .trouble(found.all.isEmpty ? "\(name) has no open window" : "\(name) has no window with that title, only: \(found.all.prefix(20).map(quoted).joined(separator: ", "))")
        }
        app.unhide()
        app.activate()
        for _ in 0..<30 where !app.isActive { try? await Task.sleep(for: .milliseconds(50)) }
        return .told("The window \(quoted(title)) of \(name) is in front.")
    }

    private static func windows(of pid: pid_t) -> [AXUIElement] {
        AXRead.elements(AXRead.value(AXRead.app(pid), "AXWindows")).filter { AXRead.text(AXRead.value($0, "AXRole")) == "AXWindow" }
    }

    private static func quoted(_ title: String) -> String { "“\(title.prefix(80))”" }
}
