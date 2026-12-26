// A made-up screen, user, brain and pair of hands for the drills. It writes down what happened, in order.

import CoreGraphics
import Foundation

actor GateStage {
    struct Scene {
        /// What is at the top left, and what is further down.
        var at = Place(), over: Place?
        var focus = Place()
        /// What is there once the user has answered, or a Tab was typed; and after the next look.
        var later: Place?, thenAgain: Place?
        var isOwn = false
        var risky: Bool? = false
        var answer = Question.Answer.yes
        /// Milliseconds before the user answers.
        var patience = 5
        /// The model's text comes letter by letter.
        var slowly = false
    }

    private(set) var log: [String] = []
    private var scene: Scene
    private let line = GateLine()

    init(_ scene: Scene) { self.scene = scene }

    private func note(_ what: String) { log.append(what) }

    private func look(at point: CGPoint) -> Place {
        defer { settle() }
        return point.x > 100 ? scene.over ?? scene.at : scene.at
    }

    private func look() -> Place { defer { settle() }; return scene.focus }

    private var hasChanged = false
    private func change() {
        guard let later = scene.later else { return }
        (scene.at, scene.focus) = (later, later)
        scene.later = nil
        hasChanged = true
    }
    private func settle() {
        guard hasChanged, let again = scene.thenAgain else { return }
        (scene.at, scene.focus) = (again, again)
        scene.thenAgain = nil
    }

    private func answer(_ patience: Int) async -> Question.Answer {
        note("ask")
        do { try await Task.sleep(for: .milliseconds(patience)) } catch { note("closed"); return .no }
        change()
        return scene.answer
    }

    private func carry(_ step: Step) -> Double {
        switch step {
        case .text(let text):
            note("text " + text.replacingOccurrences(of: "\n", with: "⏎").replacingOccurrences(of: "\t", with: "⇥"))
            if text.contains("\t") { change() }
        case .event(let name, let arguments, _): note("\(name) \(arguments.joined(separator: ","))")
        case .bad(let what): note("bad \(what)")
        }
        return 1
    }

    private var senses: GateSenses {
        let scene = scene
        return GateSenses(
            at: { await self.look(at: $0) }, focus: { await self.look() }, isOwnKeyboard: { scene.isOwn },
            isRisky: { _, _, _ in await self.note("check"); return scene.risky },
            ask: { _, _ in await self.answer(scene.patience) },
            carry: { step, _ in await self.carry(step) }, letGo: { _ in await self.note("let go") },
            points: { name, arguments in
                let numbers = arguments.compactMap(Double.init)
                if name == "drag" { return [CGPoint(x: numbers[0], y: numbers[1]), CGPoint(x: numbers[2], y: numbers[3])] }
                return [numbers.count == 2 ? CGPoint(x: numbers[0], y: numbers[1]) : CGPoint(x: 5, y: 5)]
            },
            aim: { name, points in .event(name, points.flatMap { ["\(Int($0.x))", "\(Int($0.y))"] }, []) },
            hold: { _ in self.soon("hold") }, resume: { _, letGo in self.soon(letGo ? "resume free" : "resume") },
            pause: { _ in }
        )
    }

    /// For the senses that do not wait: written down before the next thing can be.
    private nonisolated func soon(_ what: String) {
        let written = DispatchSemaphore(value: 0)
        Task.detached { await self.note(what); written.signal() }
        written.wait()
    }

    /// Each program is one action of the model; a refusal ends the play, as it ends a session.
    /// `takenOverAfter` is the number of programs after which the user takes the Mac for a moment.
    func play(_ programs: [String], for request: String = "", takenOverAfter: Int? = nil, stopAfter: Int? = nil) async {
        let gate = Gate(senses: senses), over = Once<Bool>()
        if !request.isEmpty { gate.hear(request, alsoBefore: false) }
        for (act, program) in programs.enumerated() {
            var reader = RilReader()
            for step in scene.slowly ? program.flatMap({ reader.feed(Substring(String($0))) }) : reader.feed(Substring(program)) {
                line.add {
                    switch await gate.pass(step, act: act + 1, ticket: 0) {
                    case .skipped: await self.note("skipped")
                    case .refused(let answer):
                        await self.note("refused \(answer)")
                        self.line.drop()
                        over.give(true)
                    case .done, .dropped: break
                    }
                }
            }
            if takenOverAfter == act + 1 { line.add { gate.wasTakenOver() } }
        }
        line.add { over.give(true) }
        if let stopAfter {
            try? await Task.sleep(for: .milliseconds(stopAfter))
            line.drop()
            try? await Task.sleep(for: .milliseconds(60))
            return
        }
        _ = await over.wait(atMost: 3, otherwise: false)
    }
}
