// open!"~/Desktop/lists/plan.txt": a document or a folder by its path, by way of Finder's own windows. Asking
// macOS for the file instead would need the user's permission for every folder, which Baaz has no other use for.

import AppKit

extension Session {
    func open(path: String, act: Int, through gate: Gate, ticket: Int, _ end: (Gate.Outcome) -> Void) async {
        var parts = path.split(separator: "/").map(String.init)
        guard let name = parts.last, parts.count > 1 || path.hasPrefix("/") else { return end(.skipped("that is no path of a file")) }
        guard FinderHabits.isDocument(name) || (name as NSString).pathExtension.isEmpty else { return end(.skipped("only documents and folders open by their path; double! it in Finder")) }
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else { return end(.skipped("Finder is not running")) }
        let pid = finder.processIdentifier
        parts.removeLast()

        // What is on the desktop itself is there to be opened, whatever window is in front.
        if parts == ["~", "Desktop"] {
            guard let item = await Reach.shared.ask({ DesktopReader.read() }).first(where: { Self.fits($0.title, name) }) else { return end(.skipped("there is no “\(name)” on the desktop")) }
            return end(await gate.pass(Reach.shared.opening(item, in: pid), at: item.center, act: act, ticket: ticket))
        }
        if let trouble = await Opener.open("Finder") { return end(.skipped(trouble)) }
        let start = path.hasPrefix("/") ? "/" : "", folder = start + parts.joined(separator: "/")
        // Without an ending it is most likely a folder.
        if !FinderHabits.isDocument(name) {
            switch await go(to: start + (parts + [name]).joined(separator: "/"), called: name, act: act, through: gate, ticket: ticket) {
            case .done(let time): return end(.done(time))
            case .skipped: gate.forgive()
            case let other: return end(other)
            }
        }
        let there = await go(to: folder, called: parts == ["~"] ? NSUserName() : parts.last ?? "", act: act, through: gate, ticket: ticket)
        guard case .done = there else { return end(there) }
        for _ in 0..<12 where !Task.isCancelled {
            let files = await Reach.shared.ask { ControlWalk.scene(of: pid, detailed: true)?.controls.filter(\.isFile) ?? [] }
            guard let file = files.first(where: { Self.fits($0.title, name) }) else { try? await Task.sleep(for: .milliseconds(100)); continue }
            // Finder drops it now and then while its window is still opening.
            for _ in 0..<2 {
                let outcome = await gate.pass(Reach.shared.opening(file, in: pid), at: file.center, act: act, ticket: ticket)
                guard case .done = outcome else { return end(outcome) }
                if await Self.hasOpened(file.title) { return end(outcome) }
            }
            return end(.skipped("“\(name)” is in front of you in Finder but did not open; double! it"))
        }
        end(.skipped("“\(name)” does not show in that folder; its files are in the list"))
    }

    /// Has Finder show a folder, by its own question for a path.
    private func go(to folder: String, called name: String, act: Int, through gate: Gate, ticket: Int) async -> Gate.Outcome {
        for (place, step) in ([.event("key", ["cmd", "shift", "g"], []), .event("key", ["cmd", "a"], []), .text(folder), .event("key", ["return"], [])] as [Step]).enumerated() {
            if place == 1, !(await Renaming.isOpen()) { return .skipped("Finder did not ask for a path; look for the file there") }
            if place == 3 { try? await Task.sleep(for: .milliseconds(350)) }
            let outcome = await gate.pass(step, act: act, ticket: ticket)
            guard case .done = outcome else {
                await Reach.shared.ask { FinderWindow.closePathQuestion() }
                return outcome
            }
        }
        if await Renaming.isInside(name) { return .done(Clock.ms()) }
        await Reach.shared.ask { FinderWindow.closePathQuestion() }
        return .skipped("Finder did not go to \(folder); look for it there")
    }

    /// Whether some app has a window for it now.
    private static func hasOpened(_ name: String) async -> Bool {
        for _ in 0..<24 where !Task.isCancelled {
            let isThere = await Reach.shared.ask {
                let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && $0.isActive || $0.processIdentifier == SystemQuestions.appBelow()?.processIdentifier }
                return apps.contains { app in
                    AXRead.window(of: AXRead.app(app.processIdentifier)).flatMap { AXRead.text(AXRead.value($0, "AXTitle")) }.map { fits($0, name) || $0.lowercased().contains(name.lowercased()) } ?? false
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
