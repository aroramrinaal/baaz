// The app in front, which is where Baaz will act. Only apps with a Dock icon count: not Baaz,
// and not the helpers behind macOS's own prompts.

import AppKit

@MainActor final class FrontApp: ObservableObject {
    static let shared = FrontApp()
    @Published private(set) var name = ""
    @Published private(set) var icon: NSImage?

    private init() {
        read(NSWorkspace.shared.menuBarOwningApplication)
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            MainActor.assumeIsolated { self?.read(app) }
        }
    }

    private func read(_ app: NSRunningApplication?) {
        guard let app, app.activationPolicy == .regular else { return }
        name = app.localizedName ?? ""
        icon = app.icon
    }
}
