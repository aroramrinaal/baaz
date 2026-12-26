// What Baaz needs, whether each is there, and how to get it. Without the microphone it can still be typed to.
// Asking opens macOS's own prompt first, then the right page of System Settings.

import AppKit
import AVFoundation

enum Permission: String, CaseIterable, Identifiable {
    case screen, control, microphone, key

    var id: String { rawValue }

    var isGranted: Bool {
        switch self {
        case .screen: CGPreflightScreenCaptureAccess()
        case .control: AXIsProcessTrusted()
        case .microphone: AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        case .key: Arguments.value("brain") != nil || SarvamKey.value != nil
        }
    }

    @MainActor func ask() {
        switch self {
        case .screen:
            if !CGRequestScreenCaptureAccess() { open("Privacy_ScreenCapture") }
        case .control:
            if !AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) { open("Privacy_Accessibility") }
        case .microphone:
            if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined { AVCaptureDevice.requestAccess(for: .audio) { _ in } } else { open("Privacy_Microphone") }
        case .key: WelcomeWindow.show()
        }
    }

    var isOptional: Bool { self == .microphone }

    static var allNeededGranted: Bool { allCases.allSatisfy { $0.isGranted || $0.isOptional } }

    /// The same, leaving one out: the key is known only after it has been looked for.
    static func allNeededGranted(besides other: Permission) -> Bool {
        allCases.allSatisfy { $0 == other || $0.isGranted || $0.isOptional }
    }

    /// True once: Baaz was set up before it could listen, or the microphone was never asked for.
    static func shouldOfferMicrophone() -> Bool {
        guard AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined, !UserDefaults.standard.bool(forKey: "offeredMicrophone") else { return false }
        UserDefaults.standard.set(true, forKey: "offeredMicrophone")
        return true
    }

    private func open(_ page: String) {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(page)") else { return }
        NSWorkspace.shared.open(url)
    }
}
