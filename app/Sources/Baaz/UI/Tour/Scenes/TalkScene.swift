// The third scene: ⌥Space is held and a request is spoken. The wing opens with the voice, the words
// are written as they are heard, and Baaz adds the reminder and answers.

import SwiftUI

struct TalkScene: View {
    enum Beat: SceneBeat {
        case resting, keys, holding, speaking, released, working, added, done, clearing

        var lasts: Double {
            switch self {
            case .resting: 0.9
            case .keys: 0.7
            case .holding: 0.9
            case .speaking: 3.5
            case .released: 1.3
            case .working: 1.1
            case .added: 1.3
            case .done: 4.4
            case .clearing: 0.9
            }
        }

        static let still = Beat.done
    }

    private static let said = "कल सुबह 9 बजे Priya को call करना याद दिलाना"
    private static let reply = "ठीक है, कल सुबह 9 बजे याद दिला दूँगा।"
    @State private var beat = Beat.resting

    var body: some View {
        SceneStage(bar: DemoBar(look: look, app: .reminders, outcome: run?.outcome), run: run) {
            RemindersWindow(added: beat >= .added && beat < .clearing).frame(height: TourStyle.windowHeight)
        } between: {
            KeyCaps(isDown: beat == .holding || beat == .speaking)
                .opacity(beat >= .keys && beat <= .released ? 1 : 0)
                .scaleEffect(beat < .keys ? 0.92 : 1)
                .animation(.settle, value: beat)
        }
        .animation(.unfold, value: beat)
        .plays($beat)
    }

    private var run: Run? {
        guard beat >= .working, beat < .clearing else { return nil }
        var run = Run(Self.said)
        if beat >= .added { run.add(Move(id: 0, symbol: "checklist", label: "Add reminder “\(RemindersWindow.title)”")) }
        if beat >= .done { run.end(.done, Self.reply) }
        return run
    }

    private var look: DemoBar.Look {
        switch beat {
        case .resting, .keys, .clearing: .folded
        case .holding: .listening("")
        case .speaking: .listening(Self.said)
        case .released: .finishing(Self.said)
        case .working: .working("On it…")
        case .added: .working("Add reminder “\(RemindersWindow.title)”")
        case .done: .asking("")
        }
    }
}
