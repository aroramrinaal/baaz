// What the falcon in the menu bar tells at a glance, and which of several things at once it tells. It has room for two
// or three words, so of a task it names only the app Baaz is in: steps and answers have the card.

import Foundation

enum IconMood: Equatable {
    case resting
    /// The key is down; whether the microphone gives sound yet.
    case listening(isReady: Bool)
    /// The last words are on their way.
    case finishing
    /// A hold came to nothing.
    case unheard(String)
    /// The brain is being started, which takes a moment the first time.
    case starting
    case working(String)
    /// The user has the Mac just now.
    case paused
    /// It waits for a yes or a no.
    case asking
    /// For a moment, when a task has ended.
    case done, failed
    /// Something keeps it from working until the user has seen to it.
    case trouble(String)

    var isAwake: Bool { self != .resting }

    /// A click on the square ends the task.
    var canStop: Bool {
        switch self {
        case .starting, .working, .paused: true
        default: false
        }
    }

    var isEnd: Bool { self == .done || self == .failed }

    @MainActor static func of(_ model: Model, in app: String) -> IconMood {
        switch model.voicePhase {
        case .opening: return .listening(isReady: false)
        case .listening, .hearing: return .listening(isReady: true)
        case .finishing: return .finishing
        case .note(let note): return .unheard(IconWords.of(note))
        case .idle: break
        }
        if model.question != nil { return .asking }
        if model.busy {
            if model.brakes.isOn { return .paused }
            return model.local == nil && model.state == .connecting ? .starting : .working(ShortName.of(app))
        }
        return model.trouble.map { .trouble(IconWords.of($0)) } ?? .resting
    }

    /// For the tooltip and VoiceOver, where there is room.
    var words: String {
        switch self {
        case .resting: "Baaz"
        case .listening: "Baaz is listening"
        case .finishing: "Baaz is finishing your words"
        case .unheard(let why), .trouble(let why): "Baaz: \(why)"
        case .starting: "Baaz is starting"
        case .working(let app): app.isEmpty ? "Baaz is working" : "Baaz is working in \(app)"
        case .paused: "Baaz is paused while you use the Mac"
        case .asking: "Baaz is waiting for a yes or a no"
        case .done: "Baaz is done"
        case .failed: "Baaz could not do it"
        }
    }
}
