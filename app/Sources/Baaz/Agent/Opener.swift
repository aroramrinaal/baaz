// open!"Reminders" and open!"https://…": straight to the app or page, not by way of the Dock, where the
// model may hit the icon next to it. Only apps that are installed and web addresses are opened;
// documents and folders are in Session+Paths.

import AppKit

enum Opener {
    /// Nil when it is open and in front, otherwise what went wrong, for the model.
    static func open(_ what: String) async -> String? {
        let what = what.trimmingCharacters(in: .whitespacesAndNewlines)
        if let url = URL(string: what), ["https", "http"].contains(url.scheme?.lowercased()), url.host() != nil { return await visit(url) }
        guard let app = await AppShelf.shared.ready().find(what) else { return "there is no app called \(what) on this Mac" }
        do { _ = try await NSWorkspace.shared.openApplication(at: app.url, configuration: .init()) } catch { return "\(app.name) did not open" }
        return await comesUp(app.id) ? nil : "\(app.name) was opened but has not come to the front yet"
    }

    private static func visit(_ url: URL) async -> String? {
        let front = NSWorkspace.shared.frontmostApplication
        let ahead = front.flatMap { AppHabits.isBrowser($0.bundleIdentifier ?? "") ? $0.bundleURL : nil }
        guard let browser = ahead ?? NSWorkspace.shared.urlForApplication(toOpen: url), let id = Bundle(url: browser)?.bundleIdentifier else { return "there is no browser" }
        do { _ = try await NSWorkspace.shared.open([url], withApplicationAt: browser, configuration: .init()) } catch { return "the page did not open" }
        return await comesUp(id) ? nil : "the browser has not come to the front yet"
    }

    static func comesUp(_ id: String) async -> Bool {
        for _ in 0..<120 where !Task.isCancelled {
            if NSWorkspace.shared.frontmostApplication?.bundleIdentifier?.lowercased() == id.lowercased() { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }
}
