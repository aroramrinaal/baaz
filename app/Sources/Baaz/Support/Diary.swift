// What Baaz did and how long it took, line by line, to find out why a task got stuck. Only kept when
// Baaz was started with --log, only on this Mac, and only for the latest start. Typed text is not in it.

import Foundation

enum Diary {
    static let file = FileManager.default.homeDirectoryForCurrentUser.appending(path: "Library/Logs/Baaz.log")
    static let isOn = Arguments.has("log")
    private static let queue = DispatchQueue(label: "diary", qos: .utility)
    private static let start = Date()
    private static let handle: FileHandle? = {
        guard isOn, FileManager.default.createFile(atPath: file.path, contents: nil, attributes: [.posixPermissions: 0o600]) else { return nil }
        return try? FileHandle(forWritingTo: file)
    }()

    static func note(_ line: @autoclosure () -> String) {
        guard isOn else { return }
        let time = Date().timeIntervalSince(start), line = line()
        queue.async { handle?.write(Data((String(format: "%8.2f  ", time) + line.replacingOccurrences(of: "\n", with: " ") + "\n").utf8)) }
    }

    /// An action in RIL without what it types.
    static func quiet(_ ril: String) -> String {
        ril.replacing(#/((?:remind|event|agenda|change|copy|replace|select)!).*/#) { "\($0.output.1)(…)»" }.replacing(#/(type!|(?:fill|rename)!#\d+,\s*)"((?:[^"\\]|\\.)*)"?/#) { "\($0.output.1)(\($0.output.2.count) letters)" }
    }
}
