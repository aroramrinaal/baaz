// Finder's windows: how many there are, and closing its question for a path, which holds up everything else
// in Finder for as long as it is open. Only on Reach's queue.

import AppKit
import ApplicationServices

enum FinderWindow {
    private static var app: AXUIElement? {
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first.map { AXRead.app($0.processIdentifier) }
    }

    static func count() -> Int { app.map { AXRead.elements(AXRead.value($0, "AXWindows")).count } ?? 0 }

    /// Without a key, which might go to a window of macOS in front of it. A question that is still opening
    /// takes the press and stays, so it is looked at again.
    static func closePathQuestion() async {
        for _ in 0..<8 {
            guard await Reach.shared.ask({ pressClose() }) else { return }
            try? await Task.sleep(for: .milliseconds(150))
        }
    }

    /// Whether it was still open.
    private static func pressClose() -> Bool {
        var wasOpen = false
        for window in app.map({ AXRead.elements(AXRead.value($0, "AXWindows")) }) ?? [] {
            for sheet in AXRead.elements(AXRead.value(window, "AXChildren")) where AXRead.text(AXRead.value(sheet, "AXIdentifier")) == pathQuestion {
                wasOpen = true
                for part in AXRead.elements(AXRead.value(sheet, "AXChildren")) where AXRead.text(AXRead.value(part, "AXIdentifier")) == "CloseButton" {
                    AXUIElementPerformAction(part, "AXPress" as CFString)
                }
            }
        }
        return wasOpen
    }

    /// What Finder calls it, in every language.
    static let pathQuestion = "GoToWindow"
}
