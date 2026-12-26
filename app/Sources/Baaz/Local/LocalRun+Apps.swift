// Opening, switching to and quitting apps, and opening web addresses.

import AppKit

extension LocalRun {
    /// `ready` waits for a window too, for the step that comes after.
    func open(_ app: MacApp, ready: Bool) async -> StepEnd {
        note("arrow.up.forward.app", "Open \(app.name)")
        let settings = NSWorkspace.OpenConfiguration()
        do { _ = try await NSWorkspace.shared.openApplication(at: app.url, configuration: settings) } catch { return .failed(say.didNotOpen(app.name)) }
        guard await comesUp(app.id) else { return .failed(say.didNotComeUp(app.name)) }
        if ready { await hasWindow() }
        return .done(say.opened(app.name))
    }

    func quit(_ named: MacApp?) async -> StepEnd {
        guard let id = named?.id ?? front?.bundleIdentifier, id.lowercased() != "com.apple.finder" else { return .unsure }
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: id).first(where: { !$0.isTerminated && $0.processIdentifier != getpid() }) else {
            return .done(say.wasNotOpen(named?.name ?? id))
        }
        let name = named?.name ?? app.localizedName ?? id
        // The request named it, and an app with unsaved work asks by itself.
        guard !Task.isCancelled else { return .declined(say.left) }
        note("xmark.app", "Quit \(name)")
        app.terminate()
        for _ in 0..<50 where !app.isTerminated && !Task.isCancelled { await pause(100) }
        return app.isTerminated ? .done(say.hasQuit(name)) : .failed(say.stillOpen(name))
    }

    /// In the browser that was named, or the one in front, or the usual one.
    func visit(_ url: URL, in named: MacApp?) async -> StepEnd {
        let ahead = front.flatMap { AppHabits.isBrowser($0.bundleIdentifier ?? "") ? $0.bundleURL : nil }
        guard let browser = named?.url ?? ahead ?? NSWorkspace.shared.urlForApplication(toOpen: url) else { return .unsure }
        let host = url.host() ?? url.absoluteString
        let query = SearchPage.query(of: url)
        note(query == nil ? "globe" : "magnifyingglass", query.map { "Search “\(Narrator.short($0))”" } ?? "Open \(host)")
        do { _ = try await NSWorkspace.shared.open([url], withApplicationAt: browser, configuration: NSWorkspace.OpenConfiguration()) } catch { return .failed(say.didNotOpen(host)) }
        guard let id = Bundle(url: browser)?.bundleIdentifier, await comesUp(id) else { return .failed(say.didNotComeUp(host)) }
        await hasWindow()
        return .done(query.map(say.searched) ?? say.opened(host))
    }

    private func comesUp(_ id: String) async -> Bool {
        for _ in 0..<160 where !Task.isCancelled {
            if front?.bundleIdentifier?.lowercased() == id.lowercased() { return true }
            await pause(50)
        }
        return false
    }

    private func hasWindow() async {
        for _ in 0..<30 where !Task.isCancelled {
            if let pid = front?.processIdentifier, await Reach.shared.windowFrame(of: pid) != nil { await pause(150); return }
            await pause(100)
        }
    }
}
