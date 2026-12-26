// The words the welcome row uses for each permission: its symbol, title and why Baaz needs it.
// Kept beside the view so Permission itself stays about whether access is granted.

import SwiftUI

extension Permission {
    var symbol: String {
        switch self {
        case .screen: "rectangle.dashed.badge.record"
        case .control: "cursorarrow.rays"
        case .microphone: "mic"
        case .key: "key"
        }
    }

    var title: String {
        switch self {
        case .screen: "Screen Recording"
        case .control: "Accessibility"
        case .microphone: "Microphone"
        case .key: "Sarvam key"
        }
    }

    var why: String {
        switch self {
        case .screen: "To see your screen while it works. Pictures go to Sarvam’s model, only while you have a request running."
        case .control: "To click and type for you. Esc stops it at any time."
        case .microphone: "To talk instead of typing. It is on only while you hold ⌥Space. Baaz sends the sound to Sarvam and keeps none of it."
        case .key: "Runs the models. Found by itself if SARVAM_API_KEY is in your .zshrc, or paste it here."
        }
    }
}
