// Where the brain folder is, and which Python starts it: its own virtualenv, or uv where it is usually installed.
// The folder is the one --brain-dir or BAAZ_BRAIN_DIR names, or the nearest brain above the app that is running.

import Foundation

enum BrainLocation {
    static func folder() -> URL? {
        let files = FileManager.default
        func usable(_ url: URL) -> Bool { files.fileExists(atPath: url.appending(path: "baaz_brain/__main__.py").path) }
        for given in [Arguments.value("brain-dir"), ProcessInfo.processInfo.environment["BAAZ_BRAIN_DIR"]] {
            if let given { let url = URL(fileURLWithPath: given); return usable(url) ? url : nil }
        }
        var at = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath().deletingLastPathComponent()
        for _ in 0..<8 {
            let candidate = at.appending(path: "brain")
            if usable(candidate) { return candidate }
            at = at.deletingLastPathComponent()
        }
        return nil
    }

    static func python(in folder: URL) -> (URL, [String])? {
        let files = FileManager.default
        let own = folder.appending(path: ".venv/bin/python")
        if files.isExecutableFile(atPath: own.path) { return (own, []) }
        let home = files.homeDirectoryForCurrentUser.path
        for path in ["\(home)/.local/bin/uv", "/opt/homebrew/bin/uv", "/usr/local/bin/uv"] where files.isExecutableFile(atPath: path) {
            return (URL(fileURLWithPath: path), ["run", "python"])
        }
        return nil
    }
}
