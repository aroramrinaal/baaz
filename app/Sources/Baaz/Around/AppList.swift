// The apps that are running, with a name for each that stays the same: A3 is one app until it quits, and no
// other app gets that name afterwards. Only apps with a Dock icon count, and never Baaz.

import AppKit

final class AppList: @unchecked Sendable {
    static let shared = AppList()

    struct Entry: Equatable {
        let number: Int, name: String, id: String, pid: pid_t
        let isInFront: Bool, isHidden: Bool
    }

    private let lock = NSLock()
    private var numbers: [pid_t: Int] = [:], last = 0

    func now() -> [Entry] {
        let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && !$0.isTerminated && $0.processIdentifier != getpid() }
        lock.lock(); defer { lock.unlock() }
        let alive = Set(apps.map(\.processIdentifier))
        numbers = numbers.filter { alive.contains($0.key) }
        return apps.map { app in
            let pid = app.processIdentifier
            if numbers[pid] == nil { last += 1; numbers[pid] = last }
            return Entry(number: numbers[pid]!, name: app.localizedName ?? app.bundleIdentifier ?? "?", id: app.bundleIdentifier ?? "", pid: pid, isInFront: pid == front, isHidden: app.isHidden)
        }
    }

    enum Found { case app(NSRunningApplication, String), notRunning(String), unknown(String) }

    /// `what` is A3, or a name as people say it.
    func find(_ what: String) async -> Found {
        let what = what.trimmingCharacters(in: .whitespacesAndNewlines), all = now()
        func running(_ entry: Entry) -> Found { NSRunningApplication(processIdentifier: entry.pid).map { .app($0, entry.name) } ?? .notRunning(entry.name) }
        if let match = what.wholeMatch(of: #/[Aa](\d+)/#), let number = Int(match.1) {
            return all.first { $0.number == number }.map(running) ?? .unknown("there is no running app \(what)")
        }
        let key = Spelling.key(what)
        if let same = all.first(where: { Spelling.key($0.name) == key }) { return running(same) }
        guard let app = await AppShelf.shared.ready().find(what) else { return .unknown("there is no app called \(what) on this Mac; running are: \(all.map(\.name).joined(separator: ", "))") }
        return all.first { $0.id.lowercased() == app.id.lowercased() }.map(running) ?? .notRunning(app.name)
    }
}
