// Something small to say when a hold comes to nothing. It is shown in the bar for a moment, and nothing is done.

enum VoiceNote: Equatable {
    case nothingHeard, unclearAnswer, questionGone, tooLong

    var text: String {
        switch self {
        case .nothingHeard: "I didn’t hear anything. Try again?"
        case .unclearAnswer: "Was that a yes or a no?"
        case .questionGone: "You spoke as the question changed, so I did nothing."
        case .tooLong: "That was a long one. Read it over, then send it."
        }
    }
}
