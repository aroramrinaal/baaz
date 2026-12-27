// Closes Chrome tabs for browser.py and web.py: only those that the tests have opened.
//   close-tabs TITLE …          the tabs with exactly these titles
//   close-tabs --window TITLE   every tab of the window that has a tab with this title
//   close-tabs --list TITLE     only names them
import AppKit

func value(_ element: AXUIElement, _ name: String) -> CFTypeRef? { var found: CFTypeRef?; return AXUIElementCopyAttributeValue(element, name as CFString, &found) == .success ? found : nil }
func parts(_ element: AXUIElement) -> [AXUIElement] { value(element, "AXChildren") as? [AXUIElement] ?? [] }
func title(_ element: AXUIElement) -> String { value(element, "AXTitle") as? String ?? "" }

func tabs(in element: AXUIElement, depth: Int = 0) -> [AXUIElement] {
    if depth > 14 || value(element, "AXRole") as? String == "AXWebArea" { return [] }
    if value(element, "AXSubrole") as? String == "AXTabButton" { return [element] }
    return parts(element).flatMap { tabs(in: $0, depth: depth + 1) }
}

func close(_ tab: AXUIElement) -> Bool {
    func button() -> AXUIElement? { parts(tab).filter { value($0, "AXRole") as? String == "AXButton" }.last }
    // A tab in the back may have none until it is shown.
    if button() == nil { AXUIElementPerformAction(tab, "AXPress" as CFString); usleep(400_000) }
    guard let button = button() else { return false }
    AXUIElementPerformAction(button, "AXPress" as CFString)
    usleep(260_000)
    return true
}

var titles = Array(CommandLine.arguments.dropFirst())
let way = titles.first.flatMap { ["--window", "--list"].contains($0) ? titles.removeFirst() : nil } ?? ""
for chrome in NSRunningApplication.runningApplications(withBundleIdentifier: "com.google.Chrome") {
    let app = AXUIElementCreateApplication(chrome.processIdentifier)
    for _ in 0..<30 {
        let windows = (value(app, "AXWindows") as? [AXUIElement] ?? []).map { tabs(in: $0) }
        guard let ours = windows.first(where: { $0.contains { titles.contains(title($0)) } }) else { break }
        if way == "--list" { ours.forEach { print(title($0)) }; break }
        if way == "--window" {
            // One at a time, looking anew after each. Its marked tabs go last, or the rest could not be told any more.
            guard let tab = ours.first(where: { !titles.contains(title($0)) }) ?? ours.first, close(tab) else { break }
            continue
        }
        guard let tab = ours.first(where: { titles.contains(title($0)) }), close(tab) else { break }
    }
}
