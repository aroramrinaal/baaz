// The key to Sarvam: from what Baaz was started with, or else from the user's own shell, because an app
// opened from Finder does not get what .zshrc sets, or else the one that was pasted into Baaz.

import Foundation

enum SarvamKey {
    static let name = "SARVAM_API_KEY"
    private static let patience = 5.0
    private static let lock = NSLock()
    nonisolated(unsafe) private static var known = clean(ProcessInfo.processInfo.environment[name])
    nonisolated(unsafe) private static var asking: Task<String?, Never>?

    static var value: String? { lock.lock(); defer { lock.unlock() }; return known }

    /// Whoever asks while the shell is starting waits for that same answer. A shell without a key is
    /// asked again the next time, since the user may have added it.
    static func find() async -> String? {
        if let value { return value }
        return await search().value
    }

    /// Takes a key the user pasted, now and for the next start.
    static func keep(_ key: String) async -> Bool {
        guard let key = clean(key), await Task.detached(operation: { KeyStore.write(key) }).value else { return false }
        settle(key)
        return true
    }

    private static func search() -> Task<String?, Never> {
        lock.lock(); defer { lock.unlock() }
        if let asking { return asking }
        let task = Task.detached { () -> String? in
            let found = await askShell() ?? clean(KeyStore.read())
            settle(found)
            return found
        }
        asking = task
        return task
    }

    private static func settle(_ found: String?) {
        lock.lock(); defer { lock.unlock() }
        if let found { known = found }
        asking = nil
    }

    private static func askShell() async -> String? {
        let shell = Process(), output = Pipe(), once = Once<String?>()
        shell.executableURL = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh")
        // Marked, because a shell may print other things as it starts.
        let mark = UUID().uuidString
        shell.arguments = ["-ilc", "printf '%s' \"\(mark)$\(name)\"\"\(mark)\""]
        shell.standardInput = FileHandle.nullDevice
        shell.standardOutput = output
        shell.standardError = FileHandle.nullDevice
        do { try shell.run() } catch { return nil }
        DispatchQueue.global().async {
            let text = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).components(separatedBy: mark)
            once.give(text.count == 3 ? clean(text[1]) : nil)
        }
        let found = await once.wait(atMost: patience, otherwise: nil)
        if shell.isRunning { shell.terminate() }
        return found
    }

    private static func clean(_ text: String?) -> String? {
        guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return text
    }
}
