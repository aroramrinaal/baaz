// menu!"File > Export as PDF": finds an item of the menu bar by its path, without opening the menu, and
// hands it on to be judged and pressed like any other control. Names must fit, but for "…" and case.

import AppKit
import ApplicationServices

enum MenuPath {
    enum Found { case item(AXUIElement, pid_t, CGPoint), trouble(String) }

    static func find(_ path: String) -> Found {
        guard let app = SystemQuestions.front, app.processIdentifier != getpid(), let bar = AXRead.element(AXRead.value(AXRead.app(app.processIdentifier), "AXMenuBar")) else { return .trouble("the app in front has no menus") }
        let steps = path.split(whereSeparator: { ">›→".contains($0) }).map(plain).filter { !$0.isEmpty }
        guard steps.count > 1 else { return .trouble("menu takes a path, such as \"File > New\"") }
        var here = bar, point = CGPoint.zero
        for (depth, step) in steps.enumerated() {
            let items = entries(of: here), same = items.filter { $0.name == step }
            // "Compress" is enough for Compress “plan.txt”, as long as only one begins like that.
            let fitting = same.isEmpty ? items.filter { $0.name.hasPrefix(step) && !isLoss($0.title, for: step) } : same
            guard let next = fitting.first, fitting.count == 1 else {
                let names = items.map(\.title).filter { !$0.isEmpty }.prefix(40).joined(separator: ", ")
                return .trouble(fitting.isEmpty ? "there is no \(steps[depth]) there, only: \(names)" : "there are several \(steps[depth]) there")
            }
            guard next.isEnabled else { return .trouble("\(next.title) cannot be chosen now") }
            if depth == 0, let frame = next.frame { point = CGPoint(x: frame.midX, y: frame.midY) }
            here = next.element
        }
        guard !entries(of: here).contains(where: { !$0.title.isEmpty }) else { return .trouble("\(steps.last!) opens another menu; name an item in it") }
        return .item(here, app.processIdentifier, point)
    }

    private struct Entry { let element: AXUIElement, title: String, name: String, isEnabled: Bool, frame: CGRect? }

    /// A menu's items hang from a menu of their own, one level down.
    private static func entries(of element: AXUIElement) -> [Entry] {
        var children = AXRead.elements(AXRead.value(element, "AXChildren"))
        if children.count == 1, AXRead.text(AXRead.value(children[0], "AXRole")) == "AXMenu" { children = AXRead.elements(AXRead.value(children[0], "AXChildren")) }
        return children.map { child in
            let values = AXRead.values(child, ["AXTitle", "AXEnabled", "AXPosition", "AXSize"]), title = AXRead.text(values["AXTitle"]) ?? ""
            return Entry(element: child, title: title, name: plain(title), isEnabled: values["AXEnabled"] as? Bool ?? true, frame: AXRead.frame(values))
        }
    }

    /// "Move To…" is not the beginning of "Move to Trash": what sends or deletes has to be named in full.
    static func isLoss(_ title: String, for step: String) -> Bool { (Risky.names(title) || Risky.namesBin(title)) && plain(title) != step }

    static func plain(_ title: some StringProtocol) -> String {
        title.lowercased().filter { !"“”\"‘’'".contains($0) }.replacingOccurrences(of: "…", with: "").replacingOccurrences(of: "...", with: "").trimmingCharacters(in: .whitespaces)
    }
}
