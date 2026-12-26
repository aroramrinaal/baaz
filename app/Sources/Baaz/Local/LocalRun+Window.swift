// Scrolling and closing the window in front.

import AppKit

extension LocalRun {
    func scroll(_ scroll: Scroll) async -> StepEnd {
        guard let app = front else { return .unsure }
        let pid = app.processIdentifier
        // Over the middle of the window, where the content is; the pointer may be on the bar.
        let area = hands.area()
        let seen = (await Reach.shared.windowFrame(of: pid) ?? area).intersection(area)
        guard !seen.isNull, seen.width > 20, seen.height > 20 else { return .unsure }
        let middle = CGPoint(x: seen.midX, y: seen.midY)
        let hit = await Reach.shared.hit(pid, at: middle)
        let before = await Reach.shared.trace(pid, on: hit)
        let steps = await self.steps(for: scroll, at: middle, in: app)
        guard front == app, !Task.isCancelled, !steps.isEmpty else { return .unsure }

        let up = scroll.way == .up || scroll.way == .top, far = scroll.way == .top || scroll.way == .bottom
        note(up ? "arrow.up" : "arrow.down", far ? "Go to the \(scroll.way.rawValue)" : "Scroll \(scroll.way.rawValue)", in: app.localizedName ?? "")
        for step in steps { guard await hands.carry(step) else { return .unsure } }
        // Only a scroll bar can tell for sure that nothing moved.
        let evidence = await self.evidence(since: before, in: pid, on: hit)
        return evidence == .same && before?.hasBar == true ? .failed(say.didNotScroll) : .done(say.scrolled)
    }

    private func steps(for scroll: Scroll, at point: CGPoint, in app: NSRunningApplication) async -> [Step] {
        func wheel(_ amount: Int) -> Step? { hands.aim("scroll", at: point, ["\(amount)"]) }
        switch scroll.way {
        case .up, .down:
            let amount = switch scroll.amount { case .little: 3; case .some: 8; case .lot: 24 }
            return [wheel(scroll.way == .up ? amount : -amount)].compactMap { $0 }
        case .top, .bottom:
            // In a text field Home and End would move the caret instead of the page.
            if await Reach.shared.typingPlace(in: app) == .other { return [.event("key", [scroll.way == .top ? "home" : "end"], [])] }
            return (0..<6).compactMap { _ in wheel(scroll.way == .top ? 100 : -100) }
        }
    }

    func closeWindow() async -> StepEnd {
        guard let app = front else { return .unsure }
        let pid = app.processIdentifier
        let before = await Reach.shared.trace(pid), stopped = Cancelled()
        note("xmark.rectangle", "Close the window", in: app.localizedName ?? "")
        let pressed = await withTaskCancellationHandler { await Reach.shared.closeWindow(of: pid, unless: { stopped.now }) } onCancel: { stopped.set() }
        guard pressed else { return .unsure }
        guard let before, before.windows > 0 else { return .done(say.windowClosed) }
        for _ in 0..<12 where !Task.isCancelled {
            await pause(100)
            if let now = await Reach.shared.trace(pid), now.windows < before.windows { return .done(say.windowClosed) }
        }
        return .failed(say.windowStays)
    }
}
