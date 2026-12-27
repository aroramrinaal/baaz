// What went wrong, in the two or three words the menu bar has room for. The whole of it stands in Baaz's card.

import Foundation

enum IconWords {
    static func of(_ note: VoiceNote) -> String {
        switch note {
        case .nothingHeard: "Didn’t hear you"
        case .unclearAnswer: "Yes or no?"
        case .questionGone: "Did nothing"
        case .tooLong: "Read it over"
        }
    }

    static func of(_ trouble: Trouble) -> String {
        switch trouble {
        case .permission(.screen), .permission(.control): "Needs access"
        case .permission(.microphone): "Needs the mic"
        case .permission(.key): "Needs a key"
        case .blind: "Can’t see"
        case .brain: "Can’t start"
        case .voice(let what): of(what)
        }
    }

    private static func of(_ trouble: VoiceTrouble) -> String {
        switch trouble {
        case .noMicrophone, .silentMicrophone, .microphoneLost: "No mic"
        case .offline: "Offline"
        case .wrongKey: "Check the key"
        case .noCredit: "Out of credit"
        case .busy, .slow, .dropped: "Say it again"
        case .brain: "Can’t hear"
        }
    }
}
