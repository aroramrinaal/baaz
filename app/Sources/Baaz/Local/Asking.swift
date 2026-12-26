// Holds the one open question. No answer in 15 seconds is a no, and so is everything that ends the
// request: Esc, Stop, closing the card, or asking for something else.

import Foundation

@MainActor final class Asking {
    static let patience = 15.0
    var onChange: ((Question?) -> Void)?
    private var waiting: (once: Once<Question.Answer>, id: UUID)?

    func ask(_ question: Question) async -> Question.Answer {
        answer(.no)
        guard !Task.isCancelled else { return .no }
        let once = Once<Question.Answer>()
        waiting = (once, question.id)
        onChange?(question)
        let answer = await once.wait(atMost: Self.patience, otherwise: .none)
        if waiting?.id == question.id { waiting = nil; onChange?(nil) }
        return Task.isCancelled ? .no : answer
    }

    func answer(_ answer: Question.Answer) {
        guard let waiting else { return }
        self.waiting = nil
        onChange?(nil)
        waiting.once.give(answer)
    }
}
