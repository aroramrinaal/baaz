// Chromium browsers and Electron apps describe their pages only once somebody asks. This asks, for the
// app a request is about, and takes it back after three quiet minutes, on pause and on quit, because
// it costs those apps some work. What another tool had already switched on is left on.

import AppKit
import ApplicationServices

final class WebWake {
    private struct Woken { let app: NSRunningApplication, flag: String; var sleep: DispatchWorkItem? }
    private var woken: [pid_t: Woken] = [:]
    private let queue: DispatchQueue

    init(queue: DispatchQueue) { self.queue = queue }

    /// True when the app was asked just now, so that its page is still to come.
    func wake(_ app: NSRunningApplication) -> Bool {
        let pid = app.processIdentifier
        if let known = woken[pid], known.app.isEqual(app) { rest(pid); return false }
        guard let flag = Self.flag(for: app) else { return false }
        let element = AXRead.app(pid)
        guard AXRead.value(element, flag) as? Bool != true else { return false }
        AXUIElementSetAttributeValue(element, flag as CFString, kCFBooleanTrue)
        woken[pid] = Woken(app: app, flag: flag)
        rest(pid)
        return true
    }

    func sleepAll() { Array(woken.keys).forEach(sleep) }

    private func rest(_ pid: pid_t) {
        woken[pid]?.sleep?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.sleep(pid) }
        woken[pid]?.sleep = work
        queue.asyncAfter(deadline: .now() + 180, execute: work)
    }

    private func sleep(_ pid: pid_t) {
        guard let known = woken.removeValue(forKey: pid) else { return }
        known.sleep?.cancel()
        guard !known.app.isTerminated else { return }
        AXUIElementSetAttributeValue(AXRead.app(pid), known.flag as CFString, kCFBooleanFalse)
    }

    private static func flag(for app: NSRunningApplication) -> String? {
        let id = app.bundleIdentifier?.lowercased() ?? ""
        let chromium = ["com.google.chrome", "org.chromium.", "com.microsoft.edgemac", "com.brave.browser", "company.thebrowser.", "com.vivaldi.", "com.operasoftware.", "ai.perplexity.comet"]
        if chromium.contains(where: id.hasPrefix) { return "AXEnhancedUserInterface" }
        guard let bundle = app.bundleURL else { return nil }
        let electron = bundle.appending(path: "Contents/Frameworks/Electron Framework.framework")
        return FileManager.default.fileExists(atPath: electron.path) ? "AXManualAccessibility" : nil
    }
}
