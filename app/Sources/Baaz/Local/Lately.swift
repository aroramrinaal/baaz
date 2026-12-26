// What was done last that can be done once more: "again", "thoda aur", "keep scrolling". The model's own
// scrolling is kept too, with its place, since "keep scrolling" is about the list it has just scrolled.

import AppKit

@MainActor final class Lately {
    static let shared = Lately()
    enum Deed: Equatable { case command(Command), scroll(Step) }

    private var last: (deed: Deed, app: pid_t?, at: Double)?
    /// Later than this, "again" is about something else.
    private static let patience = 60_000.0

    func did(_ command: Command) {
        switch command {
        case .scroll(let scroll) where scroll.way == .up || scroll.way == .down: keep(.command(command))
        case .sound(.up), .sound(.down), .brightness, .media(.next), .media(.previous): keep(.command(command))
        case .shortcut(let shortcut) where [.back, .forward, .nextTab, .previousTab, .undo, .redo, .zoomIn, .zoomOut, .paste].contains(shortcut): keep(.command(command))
        case .again, .keepScrolling: break
        default: last = nil
        }
    }

    func did(_ step: Step) {
        guard case .event("scroll", let arguments, let holding) = step, holding.isEmpty, arguments.count == 3 else { return }
        keep(.scroll(step))
    }

    /// Nil when it was too long ago, or in another app.
    func recall(onlyScrolling: Bool = false) -> Deed? {
        guard let last, Clock.ms() - last.at < Self.patience else { return nil }
        switch last.deed {
        case .command(.scroll), .command(.shortcut), .scroll: guard last.app == Self.front else { return nil }
        default: break
        }
        if onlyScrolling { switch last.deed { case .command(.scroll), .scroll: break; default: return nil } }
        return last.deed
    }

    private func keep(_ deed: Deed) { last = (deed, Self.front, Clock.ms()) }
    private static var front: pid_t? { NSWorkspace.shared.frontmostApplication?.processIdentifier }
}
