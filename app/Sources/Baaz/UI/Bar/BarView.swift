// The bar: a round of glass with the falcon in it while nothing goes on, and a full bar once you talk to it.

import SwiftUI

struct BarView: View {
    @ObservedObject var model: Model
    @ObservedObject private var menu = FalconMenu.shared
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
                if model.voicePhase != .idle {
                    LivingWing(phase: model.voicePhase, meter: model.voice.meter).transition(Self.arrive)
                } else if model.busy, model.brakes.waitsForUser {
                    RoundButton(symbol: "play.fill", help: "Carry on") { model.carryOn() }
                } else if model.busy {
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
        .overlay { RightClick().accessibilityHidden(true) }
        .onChange(of: open) { menu.close() }
    }

    /// Words wait for the ones before them to go and for the bar to have room, and are gone before it closes.
    private static let arrive = AnyTransition.asymmetric(
        insertion: .opacity.animation(.easeOut(duration: 0.22).delay(0.14)),
        removal: .opacity.animation(.easeOut(duration: 0.08))
    )

    private var falcon: some View {
        LivingFalcon(cues: cues)
            .contentShape(Circle().inset(by: -8))
            .onTapGesture { open ? Panel.fold() : Panel.summon() }
            .gesture(WindowDragGesture())
            .help(open ? "Fold away" : "Ask Baaz (⌥Space), or hold ⌥Space and talk")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { open ? Panel.fold() : Panel.summon() }
            .accessibilityAction(named: "Show Menu") { menu.open() }
    }

    /// While you talk the bar shows your words. While Baaz works it says what it does; click there to say something more.
    @ViewBuilder private var middle: some View {
        if model.voicePhase != .idle {
            VoiceLine(voice: model.voice).transition(Self.arrive)
        } else if model.busy, !model.composing, model.typed.isEmpty {
            StatusLine(text: status, isPaused: model.pauseText != nil)
                .contentShape(Rectangle())
                .onTapGesture { Panel.summon() }
                .transition(Self.arrive)
        } else {
            RequestField(model: model).transition(Self.arrive)
        }
    }

    private var status: String {
        if let question = model.question { return question.text }
        if let pause = model.pauseText { return pause }
        if model.local != nil, model.run?.moves.isEmpty != false { return "On it…" }
        if model.local == nil, model.state == .connecting { return "Waking up…" }
        guard let last = model.run?.moves.last else { return "Looking at the screen…" }
        return last.place.isEmpty ? last.label : "\(last.label) in \(last.place)"
    }

    private var cues: FalconCues {
        FalconCues(mood: mood, open: open || menu.isOpen, outcome: model.run?.outcome)
    }

    private var mood: FalconCues.Mood {
        if model.trouble != nil || model.state == .lost { return .troubled }
        if model.voicePhase.isHeld { return .watching }
        if model.busy { return model.brakes.isOn ? .watching : .thinking }
        return model.state == .ready ? .watching : .resting
    }
}
