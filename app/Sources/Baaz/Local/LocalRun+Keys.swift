// Shortcuts, single keys and typing, all through the hands. Letters are typed only into a field that is
// known to take them: elsewhere they are shortcuts, and into a secure field Baaz types nothing.

import AppKit

extension LocalRun {
    /// These may do their work without anything to see.
    private static let quiet: Set<Shortcut> = [.save, .undo, .redo, .reload, .zoomIn, .zoomOut, .selectAll]

    func press(_ shortcut: Shortcut) async -> StepEnd {
        guard let app = front, let keys = AppHabits.keys(for: shortcut, in: app.bundleIdentifier ?? "") else { return .unsure }
        let clipboard = NSPasteboard.general.changeCount
        guard let evidence = await send(keys, to: app) else { return .unsure }
        if shortcut == .copy || shortcut == .cut { return NSPasteboard.general.changeCount == clipboard ? .failed(say.notCopied) : .done(say.done) }
        return outcome(evidence, keys, quiet: Self.quiet.contains(shortcut))
    }

    func press(keys: [String]) async -> StepEnd {
        guard let app = front, Hands.problem(.event("key", keys, [])) == nil else { return .unsure }
        // "Press enter" is an order; only what deletes is asked about.
        var asks = ["backspace", "delete", "d"].contains(keys.last) && Risky.needsYes(keys: keys, in: app.bundleIdentifier ?? "")
        if !asks, keys.last == "return" || keys.last == "space" { asks = Risky.isRisky(dialog: await Reach.shared.dialog(in: app.processIdentifier)) }
        if asks, let no = await confirm(say.mayPressKeys(Narrator.keys(keys), in: app.localizedName ?? "")) { return no }
        guard !asks || front == app else { return .unsure }
        guard let evidence = await send(keys, to: app) else { return .unsure }
        return outcome(evidence, keys, quiet: true)
    }

    func type(_ text: String) async -> StepEnd {
        guard let app = front else { return .unsure }
        switch await Reach.shared.typingPlace(in: app) {
        case .secure: return .failed(say.secure)
        case .other: return .unsure
        case .field: break
        }
        let before = await Reach.shared.trace(app.processIdentifier)
        guard front == app, !Task.isCancelled else { return .unsure }
        note("character.cursor.ibeam", "Type “\(Narrator.short(text))”", in: app.localizedName ?? "")
        // In pieces, so that Stop also stops a long text.
        var rest = Substring(text)
        while !rest.isEmpty {
            // The rest would go wherever the user is by now.
            if await held() { return .failed(say.typedPartly) }
            guard await hands.carry(.text(String(rest.prefix(40)))) else { return .failed(say.typedNothing) }
            rest = rest.dropFirst(40)
        }
        // A field that does not count its letters cannot show that they are missing.
        let missing = await evidence(since: before, in: app.processIdentifier) == .same && (before?.written ?? -1) >= 0
        return missing ? .failed(say.typedNothing) : .done(say.typed)
    }

    func find(_ text: String) async -> StepEnd {
        guard let app = front, AppHabits.isBrowser(app.bundleIdentifier ?? ""), let keys = AppHabits.keys(for: .find, in: app.bundleIdentifier ?? "") else { return .unsure }
        // Without a find bar the text would end up in the page.
        guard await send(keys, to: app) == .changed else { return .unsure }
        return await type(text)
    }

    /// Nil when the keys were not sent.
    private func send(_ keys: [String], to app: NSRunningApplication) async -> Evidence? {
        guard Hands.problem(.event("key", keys, [])) == nil else { return nil }
        let before = await Reach.shared.trace(app.processIdentifier)
        guard front == app, !Task.isCancelled else { return nil }
        note("keyboard", "Press " + Narrator.keys(keys), in: app.localizedName ?? "")
        guard await hands.carry(.event("key", keys, [])) else { return nil }
        return await evidence(since: before, in: app.processIdentifier)
    }

    private func outcome(_ evidence: Evidence, _ keys: [String], quiet: Bool) -> StepEnd {
        let name = Narrator.keys(keys)
        switch evidence {
        case .changed: return .done(say.done)
        case .unknown: return .done(say.sent(name))
        case .same: return quiet ? .done(say.sent(name)) : .failed(say.nothing(name))
        }
    }
}
