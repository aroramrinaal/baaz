// The bar: an orb while nothing goes on, and a full bar once you talk to it.

import SwiftUI

struct BarView: View {
    @ObservedObject var model: Model
    private var open: Bool { model.expanded }

    var body: some View {
        HStack(spacing: 12) {
            orb
            if open {
                middle.frame(maxWidth: .infinity, alignment: .leading)
                FrontAppChip()
                if model.busy {
                    RoundButton(symbol: "stop.fill", help: "Stop (Esc)") { model.stop() }
                } else {
                    RoundButton(symbol: "arrow.up", help: "Send (Return)") { model.send() }
                        .opacity(model.typed.isEmpty ? 0.22 : 1)
                        .disabled(model.typed.isEmpty)
                }
            }
        }
        .padding(.horizontal, 11)
        .frame(width: open ? Metrics.barWidth : Metrics.barHeight, alignment: .leading)
        .frame(minHeight: Metrics.barHeight)
        .glass(radius: open ? Metrics.corner : Metrics.barHeight / 2)
        .contextMenu { BarMenu(model: model) }
    }

    private var orb: some View {
        Orb(mood: mood)
            .contentShape(Circle())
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

    private var mood: Orb.Mood {
        if model.trouble != nil || model.state == .lost { return .troubled }
        if model.busy { return .thinking }
        return model.state == .ready ? .watching : .resting
    }
}
