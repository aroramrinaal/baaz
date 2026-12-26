// The bar as the tour shows it: the real falcon, wing, button and status line, in a bar that is told
// what to look like and takes no clicks.

import SwiftUI

struct DemoBar: View {
    enum Look: Equatable {
        case folded
        /// The field. Words are typed out as they come; with none, the hint shows.
        case asking(String)
        case working(String)
        /// The keys are held. Words are heard one after the other.
        case listening(String)
        /// The keys are up and the last words are on their way.
        case finishing(String)
    }

    var look = Look.folded
    var app = DemoApp.notes
    var outcome: Run.Outcome?

    private var open: Bool { look != .folded }

    var body: some View {
        HStack(spacing: 12) {
            LivingFalcon(cues: cues, size: TourStyle.falcon).padding(.trailing, open ? 2 : 0).zIndex(1)
            if open {
                Group {
                    middle.frame(maxWidth: .infinity, alignment: .leading)
                    DemoChip(app: app)
                    end
                }
                .transition(Self.arrive)
            }
        }
        .padding(.leading, (TourStyle.barHeight - TourStyle.falcon) / 2)
        .padding(.trailing, open ? 9 : 0)
        .frame(width: open ? TourStyle.stage.width : TourStyle.barHeight, alignment: .leading)
        .frame(minHeight: TourStyle.barHeight)
        .geometryGroup()
        .demoGlass(radius: open ? TourStyle.corner : TourStyle.barHeight / 2)
        .animation(.unfold, value: look)
    }

    /// As in the real bar: words wait for it to have room, and are gone before it closes.
    private static let arrive = AnyTransition.asymmetric(
        insertion: .opacity.animation(.easeOut(duration: 0.22).delay(0.14)),
        removal: .opacity.animation(.easeOut(duration: 0.08))
    )

    @ViewBuilder private var middle: some View {
        switch look {
        case .folded:
            EmptyView()
        case .asking(let typed):
            if typed.isEmpty { hint("Ask Baaz anything…") } else { TypedWords(text: typed).font(TourStyle.font).foregroundStyle(Palette.ink) }
        case .working(let doing):
            StatusLine(text: doing)
        case .listening(let heard), .finishing(let heard):
            VStack(alignment: .leading, spacing: 7) {
                if heard.isEmpty { hint("I’m listening…") } else { HeardWords(text: heard) }
                if case .finishing = look { LightLine().transition(.opacity) }
            }
            .padding(.vertical, 12)
        }
    }

    /// The wing while there is a voice, and otherwise the button: send, or stop while Baaz works.
    @ViewBuilder private var end: some View {
        switch look {
        case .listening(let heard): TalkingWing(state: heard.isEmpty ? .ready : .talking)
        case .finishing: TalkingWing(state: .folded)
        case .working: button("stop.fill")
        case .asking(let typed): button("arrow.up").opacity(typed.isEmpty ? 0.22 : 1)
        case .folded: EmptyView()
        }
    }

    private func button(_ symbol: String) -> some View { RoundButton(symbol: symbol, help: "") {} }

    private func hint(_ text: String) -> some View {
        Text(text).font(TourStyle.font).foregroundStyle(Palette.softInk).lineLimit(1).transition(.opacity)
    }

    private var cues: FalconCues {
        let mood: FalconCues.Mood = switch look {
        case .working, .finishing: .thinking
        default: .watching
        }
        return FalconCues(mood: mood, open: open, outcome: outcome)
    }
}
