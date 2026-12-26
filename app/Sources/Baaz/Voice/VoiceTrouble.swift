// What can go wrong between a voice and its words, and how it is said.

import Foundation

enum VoiceTrouble: Equatable {
    case noMicrophone, silentMicrophone, microphoneLost
    case offline, wrongKey, noCredit, busy, slow, dropped
    case brain(String)

    /// From what the brain says about Sarvam's answer.
    init(code: String, status: Int?) {
        switch (code, status) {
        case ("invalid_subscription_key", _), (_, 401), (_, 403): self = .wrongKey
        case ("quota_exceeded", _), ("insufficient_quota", _), (_, 402): self = .noCredit
        case ("rate_limit_exceeded", _), (_, 429): self = .busy
        case ("unreachable", _): self = .offline
        default: self = .dropped
        }
    }

    var text: String {
        switch self {
        case .noMicrophone: "No microphone found. Connect one, or type instead."
        case .silentMicrophone: "The microphone gives no sound. Check it in Sound settings, or type instead."
        case .microphoneLost: "The microphone went away. Hold ⌥Space and say it again."
        case .offline: "Sarvam can’t be reached. Check your internet, then say it again."
        case .wrongKey: "Sarvam did not accept your key, so Baaz can’t hear you. Check the key."
        case .noCredit: "Your Sarvam account is out of credit, so Baaz can’t hear you."
        case .busy: "Sarvam is getting too many requests. Say it again in a moment."
        case .slow: "The words took too long to arrive. Say it again."
        case .dropped: "The connection dropped. Say it again."
        case .brain(let message): message
        }
    }
}
