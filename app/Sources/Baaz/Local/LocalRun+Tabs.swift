// Going to a tab and closing one by its name, without the model.

import AppKit

extension LocalRun {
    func tab(_ name: String, close: Bool) async -> StepEnd {
        guard let app = front, AppHabits.isBrowser(app.bundleIdentifier ?? "") else { return .unsure }
        let pid = app.processIdentifier, place = app.localizedName ?? ""
        let tabs = await Reach.shared.ask { AXRead.window(of: AXRead.app(pid)).map { TabStrip.of($0).tabs } ?? [] }
        guard let found = TabMatch.find(name, in: tabs.map(\.title)), !Task.isCancelled else { return .unsure }
        let tab = tabs[found], title = Narrator.short(tab.title)
        note(close ? "xmark.rectangle" : "macwindow", close ? "Close “\(title)”" : "Go to “\(title)”", in: place)
        if close {
            // Its page may ask whether to leave; the model sees that.
            return await Reach.shared.ask({ TabStrip.close(tab.element) }) == .closed ? .done(say.tabClosed(title)) : .unsure
        }
        if !tab.isShown { await Reach.shared.ask { _ = AXUIElementPerformAction(tab.element, "AXPress" as CFString) } }
        for _ in 0..<20 {
            if await Reach.shared.ask({ (AXRead.value(tab.element, "AXValue") as? NSNumber)?.boolValue ?? false }) { return .done(say.tabShown(title)) }
            await pause(40)
        }
        return .unsure
    }
}
