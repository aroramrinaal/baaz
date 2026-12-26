// open!"~/Desktop/lists/plan.txt": a document or a folder by its path, by way of Finder's own windows. Asking
// macOS for the file instead would need the user's permission for every folder, which Baaz has no other use for.

import AppKit

extension Session {
    func open(path: String, act: Int, through gate: Gate, ticket: Int, _ end: (Gate.Outcome) -> Void) async {
        var parts = path.split(separator: "/").map(String.init)
        guard let name = parts.last, parts.count > 1 || path.hasPrefix("/") else { return end(.skipped("that is no path of a file")) }
        let isDocument = FinderHabits.isDocument(name)
        guard isDocument || (name as NSString).pathExtension.isEmpty else { return end(.skipped("only documents and folders open by their path; double! it in Finder")) }

        func open(_ file: Control, in pid: pid_t) async -> Gate.Outcome { await gate.pass(Reach.shared.opening(file, in: pid), at: file.center, act: act, ticket: ticket) }
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else { return end(.skipped("Finder is not running")) }
        let pid = finder.processIdentifier
        if isDocument { parts.removeLast() }

        // What is on the desktop itself is there to be opened, whatever window is in front.
        let onDesktop = path.hasPrefix("~/Desktop/")
        if onDesktop, parts.count <= 3 {
            let wanted = isDocument && parts.count == 2 ? name : parts.last ?? ""
            guard let item = await Reach.shared.ask({ DesktopReader.read() }).first(where: { Self.fits($0.title, wanted) }) else { return end(.skipped("there is no “\(wanted)” on the desktop")) }
            let outcome = await open(item, in: pid)
            guard case .done = outcome, isDocument, parts.count == 3 else { return end(outcome) }
            guard await Renaming.isInside(wanted) else { return end(.skipped("the folder “\(wanted)” did not open")) }
        } else {
            if let trouble = await Opener.open("Finder") { return end(.skipped(trouble)) }
            let folder = (path.hasPrefix("/") ? "/" : "") + parts.joined(separator: "/")
            for (place, step) in ([.event("key", ["cmd", "shift", "g"], []), .event("key", ["cmd", "a"], []), .text(folder), .event("key", ["return"], [])] as [Step]).enumerated() {
                if place == 1, !(await Renaming.isOpen()) { return end(.skipped("Finder did not ask for a path; look for the file there")) }
                if place == 3 { try? await Task.sleep(for: .milliseconds(350)) }
                let outcome = await gate.pass(step, act: act, ticket: ticket)
                guard case .done = outcome else { return end(outcome) }
            }
            guard await Renaming.isInside(parts.last ?? "") else {
                _ = await gate.pass(.event("key", ["escape"], []), act: act, ticket: ticket)
                return end(.skipped("Finder did not go to \(folder); look for it there"))
            }
            guard isDocument else { return end(.done(Clock.ms())) }
        }
        for _ in 0..<10 where !Task.isCancelled {
            let files = await Reach.shared.ask { ControlWalk.scene(of: pid, detailed: true)?.controls.filter(\.isFile) ?? [] }
            if let file = files.first(where: { Self.fits($0.title, name) }) {
                // Finder drops it now and then while its window is still opening.
                for _ in 0..<2 {
                    let outcome = await open(file, in: pid)
                    guard case .done = outcome else { return end(outcome) }
                    if await Self.hasOpened(name) { return end(outcome) }
                }
                return end(.skipped("“\(name)” is in front of you in Finder but did not open; double! it"))
            }
            try? await Task.sleep(for: .milliseconds(100))
        }
        end(.skipped("there is no “\(name)” in that folder; its files are in the list"))
    }

    /// Whether some app has a window for it now.
    private static func hasOpened(_ name: String) async -> Bool {
        for _ in 0..<24 where !Task.isCancelled {
            let isThere = await Reach.shared.ask {
                let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && $0.isActive || $0.processIdentifier == SystemQuestions.appBelow()?.processIdentifier }
                return apps.contains { app in
                    !AppHabits.isFinder(app.bundleIdentifier ?? "") && AXRead.window(of: AXRead.app(app.processIdentifier)).flatMap { AXRead.text(AXRead.value($0, "AXTitle")) }.map { fits($0, name) || $0.lowercased().contains(name.lowercased()) } ?? false
                }
            }
            if isThere { return true }
            try? await Task.sleep(for: .milliseconds(60))
        }
        return false
    }

    /// Finder may hide the ending.
    private static func fits(_ shown: String, _ wanted: String) -> Bool {
        let shown = shown.lowercased(), wanted = wanted.lowercased()
        return shown == wanted || shown == (wanted as NSString).deletingPathExtension || (shown as NSString).deletingPathExtension == wanted
    }
}
