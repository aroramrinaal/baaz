// The three things Baaz cannot work without, whether each is there, and how to get it.
// Asking opens macOS's own prompt first, then the right page of System Settings.

import AppKit

enum Permission: String, CaseIterable, Identifiable {
    case screen, control, key

    var id: String { rawValue }

    var isGranted: Bool {
        switch self {
        case .screen: CGPreflightScreenCaptureAccess()
        case .control: AXIsProcessTrusted()
        case .key: Arguments.value("brain") != nil || ProcessInfo.processInfo.environment["SARVAM_API_KEY"]?.isEmpty == false
        }
    }

    @MainActor func ask() {
        switch self {
        case .screen:
            if !CGRequestScreenCaptureAccess() { open("Privacy_ScreenCapture") }
        case .control:
            if !AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) { open("Privacy_Accessibility") }
        case .key: break
        }
    }

    static var allGranted: Bool { allCases.allSatisfy(\.isGranted) }

    private func open(_ page: String) {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(page)") else { return }
        NSWorkspace.shared.open(url)
    }
}
