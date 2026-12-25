// The bar: a round of glass with the falcon in it while nothing goes on, and a full bar once you talk to it.

import SwiftUI

struct BarView: View {
    @ObservedObject var model: Model
    private var open: Bool { model.expanded }

    var body: some View {
        HStack(spacing: 12) {
            falcon.padding(.trailing, open ? 3 : 0).zIndex(1)
            if open {
                Group {
                    middle.frame(maxWidth: .infinity, alignment: .leading)
                    FrontAppChip()
                }
                .transition(Self.arrive)
                if model.busy {
                    RoundButton(symbol: "stop.fill", help: "Stop (Esc)") { model.stop() }
                } else {
                    RoundButton(symbol: "arrow.up", help: "Send (Return)") { model.send() }
                        .opacity(model.typed.isEmpty ? 0.22 : 1)
                        .disabled(model.typed.isEmpty)
                }
            }
        }
        .padding(.leading, (Metrics.barHeight - Metrics.falcon) / 2)
        .padding(.trailing, open ? 13 : 0)
        .frame(width: open ? Metrics.barWidth : Metrics.barHeight, alignment: .leading)
        .frame(minHeight: Metrics.barHeight)
        .geometryGroup()  // the words ride along with the bar's edge as it grows
        .glass(radius: open ? Metrics.corner : Metrics.barHeight / 2)
        .contextMenu { BarMenu(model: model) }
    }

    /// Words wait for the bar to have room for them, and are gone before it closes.
    private static let arrive = AnyTransition.asymmetric(
        insertion: .opacity.animation(.easeOut(duration: 0.22).delay(0.14)),
        removal: .opacity.animation(.easeOut(duration: 0.08))
    )

    private var falcon: some View {
        LivingFalcon(cues: cues)
            .contentShape(Circle().inset(by: -8))
            .onTapGesture { open ? Panel.fold() : Panel.summon() }
            .gesture(WindowDragGesture())
            .help(open ? "Fold away" : "Ask Baaz (⌥Space)")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { open ? Panel.fold() : Panel.summon() }
    }

    /// While Baaz works the bar says what it does; click there to say something more.
    @ViewBuilder private var middle: some View {
        if model.busy, !model.composing, model.typed.isEmpty {
            StatusLine(text: status)
                .contentShape(Rectangle())
                .onTapGesture { Panel.summon() }
                .transition(.opacity)
        } else {
            RequestField(model: model).transition(.opacity)
        }
    }

    private var status: String {
        if model.state == .connecting { return "Waking up…" }
        guard let last = model.run?.moves.last else { return "Looking at the screen…" }
        return last.place.isEmpty ? last.label : "\(last.label) in \(last.place)"
    }

    private var cues: FalconCues {
        FalconCues(mood: mood, open: open, outcome: model.run?.outcome, steps: model.run?.count ?? 0, letters: model.typed.count)
    }

    private var mood: FalconCues.Mood {
        if model.trouble != nil || model.state == .lost { return .troubled }
        if model.busy { return .thinking }
        return model.state == .ready ? .watching : .resting
    }
}
