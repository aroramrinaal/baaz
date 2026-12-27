// find!"gajar halwa": brings a thing into view by its words, wherever it is on the page, instead of scrolling and
// looking again and again. A page that loads more as one goes down is followed to its end.

import ApplicationServices
import Foundation

enum PageFinder {
    enum Found { case shown(String, at: CGPoint?), trouble(String) }
    private static let kinds = ["AXHeading": 1, "AXLink": 0, "AXButton": 0, "AXCheckBox": 0, "AXRadioButton": 0, "AXPopUpButton": 0, "AXTextField": 0, "AXTextArea": 0, "AXComboBox": 0]

    static func show(_ words: String, in pid: pid_t) async -> Found {
        guard await Reach.shared.ask({ WebPage.inFront(of: pid) != nil }) else { return .trouble("there is no page in front; use scroll! or jump!") }
        var length = -1
        for round in 0..<12 where !Task.isCancelled {
            if let (name, place) = await Reach.shared.ask({ bringUp(words, in: pid) }) { return .shown("\(name) is in view now", at: place) }
            // Further down there may be more that is loaded only once one gets there.
            let grown = await Reach.shared.ask { goDown(in: pid) }
            guard grown != length || round < 2 else { break }
            length = grown
            try? await Task.sleep(for: .milliseconds(450))
        }
        return .trouble("“\(words)” does not stand on this page. Use fewer or other words, as they may be written there, or look for a search field, a menu or a next page")
    }

    private static func bringUp(_ words: String, in pid: pid_t) -> (String, CGPoint?)? {
        guard let page = WebPage.inFront(of: pid), let best = best(words, on: page) else { return nil }
        AXUIElementPerformAction(best.element, "AXScrollToVisible" as CFString)  // it may answer with an error and scroll all the same
        var last: CGRect?
        for _ in 0..<8 {
            usleep(60_000)
            let now = AXRead.frame(AXRead.values(best.element, ["AXPosition", "AXSize"]))
            if now == last { break }
            last = now
        }
        // Text may be wider than its words; its beginning is surely on them.
        let place = last.flatMap { $0.height > 4 && $0.width > 2 ? CGPoint(x: $0.minX + min($0.width / 2, 60), y: $0.midY) : nil }
        return ("\(Control.kind(role: best.role, isSecure: false)) “\(best.name.prefix(100))”", place)
    }

    /// What can be pressed comes before a heading, and that before a passing word in a text; the whole name before a part of one.
    private static func best(_ words: String, on page: WebPage) -> (element: AXUIElement, role: String, name: String)? {
        let wanted = Spelling.words(words).joined(separator: " ")
        guard !wanted.isEmpty else { return nil }
        return page.all("AXAnyTypeSearchKey", saying: words, most: 60).compactMap { element -> (element: AXUIElement, role: String, name: String, rank: Int)? in
            let values = AXRead.values(element, ["AXRole", "AXTitle", "AXDescription", "AXValue"])
            guard let role = AXRead.text(values["AXRole"]), role != "AXWebArea", let name = AXRead.text(values["AXTitle"]) ?? AXRead.text(values["AXDescription"]) ?? AXRead.text(values["AXValue"]) else { return nil }
            let is_ = Spelling.words(name).joined(separator: " ")
            return (element, role, name, (is_ == wanted ? 0 : is_.hasPrefix(wanted) ? 4 : 8) + (kinds[role] ?? 2))
        }.min { $0.rank < $1.rank }.map { ($0.element, $0.role, $0.name) }
    }

    /// How long the page is by now.
    private static func goDown(in pid: pid_t) -> Int {
        guard let page = WebPage.inFront(of: pid) else { return 0 }
        let all = page.all("AXAnyTypeSearchKey", most: 4000)
        if let last = all.last { AXUIElementPerformAction(last, "AXScrollToVisible" as CFString) }
        return all.count
    }
}
