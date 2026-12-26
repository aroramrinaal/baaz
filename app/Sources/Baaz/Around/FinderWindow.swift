// Finder's windows: how many there are, and closing its question for a path, which holds up everything else
// in Finder for as long as it is open. Only on Reach's queue.

import AppKit
import ApplicationServices

enum FinderWindow {
    private static var app: AXUIElement? {
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first.map { AXRead.app($0.processIdentifier) }
    }

    static func count() -> Int { app.map { AXRead.elements(AXRead.value($0, "AXWindows")).count } ?? 0 }

    /// Without a key, which might go to a window of macOS in front of it.
    static func closePathQuestion() {
        for window in app.map({ AXRead.elements(AXRead.value($0, "AXWindows")) }) ?? [] {
            for sheet in AXRead.elements(AXRead.value(window, "AXChildren")) where AXRead.text(AXRead.value(sheet, "AXIdentifier")) == "GoToWindow" {
                for part in AXRead.elements(AXRead.value(sheet, "AXChildren")) where AXRead.text(AXRead.value(part, "AXIdentifier")) == "CloseButton" {
                    AXUIElementPerformAction(part, "AXPress" as CFString)
                }
            }
        }
    }
}
