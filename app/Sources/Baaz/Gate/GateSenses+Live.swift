// The gate's senses on a real Mac: accessibility, the brain, the card, the hands and the link.

import AppKit

extension GateSenses {
    static func live(link: Link, hands: Hands, onHold: @escaping @Sendable (Bool) -> Void, isInside: @escaping @Sendable () -> Bool, ask: @escaping @MainActor (Question) async -> Question.Answer) -> GateSenses {
        GateSenses(
            at: { await Reach.shared.place(at: $0) },
            focus: { await Reach.shared.focus() },
            isOwnKeyboard: { await MainActor.run { NSApp.keyWindow != nil } },
            isRisky: { await RiskCheck.needsYes($0, at: $1, for: $2) },
            ask: { question, point in await show(question, at: point, ask) },
            carry: { await hands.carry($0, ticket: $1) },
            letGo: { await hands.loosen(ticket: $0) },
            points: { hands.places($0, $1) },
            aim: { hands.aim($0, through: $1) },
            // Within a whole step the brain stays on hold from its beginning to its end.
            hold: { act in
                guard !isInside() else { return }
                onHold(true)
                link.send(["type": "hold", "act": act])
            },
            resume: { act, letGo in
                guard !isInside() else { return }
                link.send(["type": "resume", "act": act, "let_go": letGo])
                onHold(false)
            },
            pause: { try? await Task.sleep(for: .milliseconds($0)) },
            hasAddition: { place in await Reach.shared.ask { AddressBar.hasAddition(in: place) } }
        )
    }

    /// The cursor shows what the question is about.
    @MainActor private static func show(_ question: Question, at point: CGPoint?, _ ask: @MainActor (Question) async -> Question.Answer) async -> Question.Answer {
        if let point { Overlay.shared.lead(to: point, saying: "?") }
        return await ask(question)
    }
}
