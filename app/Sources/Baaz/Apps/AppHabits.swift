// What the shortcuts mean in which apps. ⌘R reloads a page in a browser and answers a mail in Mail, so
// a command an app is not known to have gives nil, and the model looks for another way.

import Foundation

enum AppHabits {
    private static let browsers: Set<String> = [
        "com.apple.safari", "com.apple.safaritechnologypreview", "com.google.chrome", "com.google.chrome.beta", "com.google.chrome.dev", "com.google.chrome.canary",
        "org.chromium.chromium", "org.mozilla.firefox", "org.mozilla.firefoxdeveloperedition", "com.microsoft.edgemac", "com.brave.browser",
        "company.thebrowser.browser", "company.thebrowser.dia", "com.vivaldi.vivaldi", "com.operasoftware.opera", "com.kagi.kagimacos", "app.zen-browser.zen", "ai.perplexity.comet",
    ]
    private static let terminals: Set<String> = ["com.apple.terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty", "dev.warp.warp-stable"]
    private static let plainTerminals: Set<String> = ["net.kovidgoyal.kitty", "org.alacritty", "io.alacritty", "com.github.wez.wezterm"]
    private static let finder = "com.apple.finder"
    private static let messengers: Set<String> = [
        "net.whatsapp.whatsapp", "com.apple.mobilesms", "ru.keepcoder.telegram", "org.telegram.desktop", "com.tinyspeck.slackmacgap", "com.hnc.discord",
        "com.microsoft.teams2", "com.apple.mail", "com.microsoft.outlook", "org.whispersystems.signal-desktop", "us.zoom.xos",
    ]

    static let spotlight = "com.apple.spotlight"

    static func isTerminal(_ id: String) -> Bool { terminals.union(plainTerminals).contains(id.lowercased()) }
    static func isFinder(_ id: String) -> Bool { id.lowercased() == finder }
    static func isBrowser(_ id: String) -> Bool { browsers.contains(id.lowercased()) }
    static func isMessenger(_ id: String) -> Bool { messengers.contains(id.lowercased()) }

    static func keys(for shortcut: Shortcut, in app: String) -> [String]? {
        let app = app.lowercased()
        let browser = browsers.contains(app), tabbed = browser || terminals.contains(app) || app == finder
        switch shortcut {
        case .undo: return ["cmd", "z"]
        case .redo: return ["cmd", "shift", "z"]
        case .copy: return ["cmd", "c"]
        case .paste: return ["cmd", "v"]
        case .cut: return ["cmd", "x"]
        case .selectAll: return ["cmd", "a"]
        case .minimise: return ["cmd", "m"]
        case .find: return ["cmd", "f"]
        case .zoomIn: return ["cmd", "="]
        case .zoomOut: return ["cmd", "-"]
        case .save: return browser || app == finder ? nil : ["cmd", "s"]
        case .reload: return browser ? ["cmd", "r"] : nil
        case .back: return browser || app == finder ? ["cmd", "["] : nil
        case .forward: return browser || app == finder ? ["cmd", "]"] : nil
        case .newTab: return tabbed ? ["cmd", "t"] : nil
        case .closeTab: return tabbed ? ["cmd", "w"] : nil
        case .newWindow: return tabbed ? ["cmd", "n"] : nil
        case .nextTab: return tabbed ? beside(app, next: true) : nil
        case .previousTab: return tabbed ? beside(app, next: false) : nil
        }
    }

    /// ⌃Tab goes by last use in Firefox and Arc.
    private static func beside(_ app: String, next: Bool) -> [String] {
        if app.hasPrefix("org.mozilla.") || app.hasPrefix("app.zen-browser") { return ["cmd", "alt", next ? "right" : "left"] }
        if app.hasPrefix("company.thebrowser") { return ["cmd", "alt", next ? "down" : "up"] }
        return next ? ["ctrl", "tab"] : ["ctrl", "shift", "tab"]
    }
}
