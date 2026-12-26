// The words the welcome row uses for each permission: its symbol, title and why Baaz needs it.
// Kept beside the view so Permission itself stays about whether access is granted.

import SwiftUI

extension Permission {
    var symbol: String {
        switch self {
        case .screen: "rectangle.dashed.badge.record"
        case .control: "cursorarrow.rays"
        case .key: "key"
        }
    }

    var title: String {
        switch self {
        case .screen: "Screen Recording"
        case .control: "Accessibility"
        case .key: "Sarvam key"
        }
    }

    var why: String {
        switch self {
        case .screen: "To see your screen while it works. Pictures go to Sarvam’s model, only while you have a request running."
        case .control: "To click and type for you. Esc stops it at any time."
        case .key: "Runs the models. Found by itself if SARVAM_API_KEY is in your .zshrc, or paste it here."
        }
    }
}
