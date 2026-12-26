// The apps the tour pretends to work in, with the icons they have on this Mac.

import AppKit

enum DemoApp: String, CaseIterable {
    case notes = "Notes", calendar = "Calendar", music = "Music", safari = "Safari", reminders = "Reminders"

    var name: String { rawValue }
    var icon: NSImage? { Self.icons[self] }

    private var bundle: String {
        switch self {
        case .notes: "com.apple.Notes"
        case .calendar: "com.apple.iCal"
        case .music: "com.apple.Music"
        case .safari: "com.apple.Safari"
        case .reminders: "com.apple.reminders"
        }
    }

    /// Looked up once. An app that is not there goes without a picture.
    private static let icons: [DemoApp: NSImage] = Dictionary(uniqueKeysWithValues: allCases.compactMap { app in
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundle).map { (app, NSWorkspace.shared.icon(forFile: $0.path)) }
    })
}
