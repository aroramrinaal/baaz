// The second scene: Baaz does what was asked. It opens Safari, types, clicks with its own pointer,
// and says what it found. Each step lands on the card as it is taken.

import SwiftUI

struct ActScene: View {
    enum Beat: SceneBeat {
        case asking, looking, opened, typed, reaching, clicked, done, clearing

        var lasts: Double {
            switch self {
            case .asking: 1.6
            case .looking: 1.3
            case .opened: 1.2
            case .typed: 1.5
            case .reaching: 1.0
            case .clicked: 1.5
            case .done: 4.4
            case .clearing: 0.9
            }
        }

        static let still = Beat.done
    }

    private static let request = "Delhi ka mausam batao"
    private static let reply = "दिल्ली में अभी 14°C है, हल्का कोहरा है।"
    /// Where the pointer sets out from, and the offer it goes to.
    private static let start = CGPoint(x: 322, y: 176)
    @State private var beat = Beat.asking

    var body: some View {
        SceneStage(bar: DemoBar(look: look, app: isOpen ? .safari : .notes, outcome: run?.outcome), run: run) {
            // Safari opens over what was in front when you asked.
            ZStack {
                NotesWindow(isWide: true).opacity(isOpen ? 0 : 1)
                if isOpen { SafariWindow(phase: phase).transition(.opens) }
            }
            .frame(height: TourStyle.windowHeight)
        } between: {
            EmptyView()
        }
        .overlay {
            DemoPointer(
                spot: beat >= .reaching ? SafariWindow.offerSpot : Self.start,
                isShown: beat == .reaching || beat == .clicked,
                clicks: beat >= .clicked ? 1 : 0,
                saying: beat == .reaching ? "Clicking “\(SafariWindow.offer)”" : ""
            )
        }
        .animation(.unfold, value: beat)
        .plays($beat)
    }

    private var isOpen: Bool { beat >= .opened && beat < .clearing }

    private var phase: SafariWindow.Phase {
        switch beat {
        case .typed: .typed
        case .reaching: .pointedAt
        case .clicked, .done: .loaded
        default: .blank
        }
    }

    /// The task so far. The same value the real card is drawn from.
    private var run: Run? {
        guard beat >= .looking, beat < .clearing else { return nil }
        var run = Run(Self.request)
        if beat >= .opened { run.add(Move(id: 0, symbol: "arrow.up.forward.app", label: "Open Safari")) }
        if beat >= .typed { run.add(Move(id: 1, symbol: "character.cursor.ibeam", label: "Type “\(SafariWindow.typed)”", place: "Safari")) }
        if beat >= .clicked { run.add(Move(id: 2, symbol: "cursorarrow.click", label: "Click", place: "Safari")) }
        if beat >= .done { run.end(.done, Self.reply) }
        return run
    }

    /// The bar says what the last step was, as the real one does.
    private var look: DemoBar.Look {
        guard let run else { return beat == .asking ? .asking(Self.request) : .folded }
        guard run.isLive else { return .asking("") }
        guard let last = run.moves.last else { return .working("Looking at the screen…") }
        return .working(last.place.isEmpty ? last.label : "\(last.label) in \(last.place)")
    }
}
