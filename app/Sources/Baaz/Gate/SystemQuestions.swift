// Windows of macOS that ask the user for a permission or a password. They are about what apps may do on this
// Mac, Baaz among them, so nobody but the user answers them, whatever the model wants or the user has said.

import AppKit

enum SystemQuestions {
    static let words = "that is a question of macOS about permissions or a password, and only the user may answer it; go on without it, or end with fail! and say that it is waiting"

    static func owns(_ place: Place) -> Bool { apps.contains(place.app.lowercased()) }

    static func owns(_ app: NSRunningApplication) -> Bool { owns(id: app.bundleIdentifier ?? "") }
    static func owns(id: String) -> Bool { apps.contains(id.lowercased()) }

    /// Whether one is on the screen, so that also a key as harmless as Esc has to look where it would go.
    static var isShowing: Bool { !showing.isEmpty }

    static var showing: Set<pid_t> {
        let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return Set(all.compactMap { $0[kCGWindowOwnerPID as String] as? pid_t }).filter { NSRunningApplication(processIdentifier: $0).map(owns) ?? false }
    }

    /// The app in front, as if macOS were not asking anything, and as if Baaz's own menu or window were not there.
    static var front: NSRunningApplication? {
        guard let front = NSWorkspace.shared.frontmostApplication, front.processIdentifier != getpid(), !owns(front) else { return appBelow() }
        return front
    }

    /// Baaz may have come to the front itself, by its menu, or nothing may be there after a window was closed. Then keys
    /// went nowhere and the model was told of no controls at all, so the app the user was in comes back first.
    static func stepBack() {
        let front = NSWorkspace.shared.frontmostApplication
        guard front == nil || front?.processIdentifier == getpid(), let app = appBelow() else { return }
        Diary.note("   nobody was in front, so \(app.localizedName ?? "") comes back")
        app.activate()
    }

    /// The app the user was in before macOS put its question in front.
    static func appBelow() -> NSRunningApplication? {
        let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        for window in all where window[kCGWindowLayer as String] as? Int == 0 {
            guard let pid = window[kCGWindowOwnerPID as String] as? pid_t, pid != getpid(), let app = NSRunningApplication(processIdentifier: pid), !owns(app), app.activationPolicy == .regular else { continue }
            return app
        }
        return NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first
    }

    private static let apps: Set<String> = [
        "com.apple.usernotificationcenter", "com.apple.securityagent", "com.apple.universalaccessauthwarn", "com.apple.coreservices.uiagent",
        "com.apple.localauthentication.uiagent", "com.apple.authkituiservice", "com.apple.accessibility.universalaccessauthwarn", "com.apple.screencaptureui.tcc",
    ]
}
