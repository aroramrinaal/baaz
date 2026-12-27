// "~" is the home folder already. The model often adds its name once more, "~/name/plan.txt", and there is
// no such place.

import Foundation

enum HomePath {
    static func fixed(_ path: String) -> String {
        let doubled = "~/" + NSUserName()
        guard path == doubled || path.hasPrefix(doubled + "/"), !FileManager.default.fileExists(atPath: NSHomeDirectory() + "/" + NSUserName()) else { return path }
        let rest = path.dropFirst(doubled.count)
        return "~" + (rest.isEmpty ? "/" : rest)
    }
}
