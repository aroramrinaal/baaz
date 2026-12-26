// What keeps Baaz from working right now, in words, and the permission that would fix it.

import Foundation

enum Trouble: Equatable {
    case permission(Permission)
    case blind
    case brain(String)

    var text: String {
        switch self {
        case .permission(.screen): "Baaz needs Screen Recording to see what you see. Allow it, then ask again."
        case .permission(.control): "Baaz needs Accessibility to click and type for you. Allow it, then ask again."
        case .permission(.key): "Baaz can’t find your Sarvam key. Add it, then ask again."
        case .blind: "The screen can’t be seen just now. Trying again."
        case .brain(let message): message
        }
    }

    var fix: Permission? {
        switch self {
        case .permission(.screen): .screen
        case .permission(.control): .control
        case .permission(.key): .key
        default: nil
        }
    }
}
