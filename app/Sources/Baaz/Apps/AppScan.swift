// Looks through the folders where apps are installed. Only the names in each app's Info.plist are read.

import AppKit

enum AppScan {
    private static let folders = [
        "/Applications", "/System/Applications", "/System/Cryptexes/App/System/Applications",
        FileManager.default.homeDirectoryForCurrentUser.appending(path: "Applications").path,
    ]

    static func run() -> AppIndex {
        var urls = [URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")]
        for folder in folders { collect(URL(fileURLWithPath: folder), deeper: true, into: &urls) }
        var seen: Set<String> = [], found: [(app: MacApp, names: [String])] = []
        for url in urls {
            guard let item = read(url), seen.insert(item.app.id.lowercased()).inserted else { continue }
            found.append(item)
        }
        return AppIndex(found)
    }

    /// Apps, and those one folder down, as in Utilities.
    private static func collect(_ folder: URL, deeper: Bool, into urls: inout [URL]) {
        let inside = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles)) ?? []
        for url in inside.sorted(by: { $0.path < $1.path }) {
            if url.pathExtension == "app" { urls.append(url) } else if deeper, url.hasDirectoryPath { collect(url, deeper: false, into: &urls) }
        }
    }

    private static func read(_ url: URL) -> (app: MacApp, names: [String])? {
        guard let data = try? Data(contentsOf: url.appending(path: "Contents/Info.plist")),
              let info = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any],
              let id = info["CFBundleIdentifier"] as? String, id != "dev.baaz.mac", id != Bundle.main.bundleIdentifier else { return nil }
        let file = url.deletingPathExtension().lastPathComponent
        var shown = FileManager.default.displayName(atPath: url.path)
        if shown.hasSuffix(".app") { shown.removeLast(4) }
        let names = [file, shown, info["CFBundleDisplayName"] as? String, info["CFBundleName"] as? String].compactMap { $0 }
        return (MacApp(id: id, name: clean(shown), url: url), names)
    }

    /// Some names carry marks nobody can see.
    private static func clean(_ name: String) -> String {
        String(String.UnicodeScalarView(name.unicodeScalars.filter { $0.properties.generalCategory != .format }))
    }
}
