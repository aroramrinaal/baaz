// The wing: how loud a voice is, as how far a wing is open. Feathers turn amber one after the other,
// so with less motion asked for the wing holds still and the colour alone tells it.

import SwiftUI

struct Wing: View {
    enum Pose { case folded, ready, open(Double) }
    let pose: Pose
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // The lowest feather is the longest, and lies on top.
            ForEach((0..<VoiceStyle.feathers).reversed(), id: \.self) { place in
                let part = Double(place) / Double(VoiceStyle.feathers - 1)
                Feather()
                    .fill(colour(part))
                    .stroke(VoiceStyle.featherEdge, lineWidth: 0.75)
                    .frame(width: VoiceStyle.wing.width * (0.8 - 0.26 * part) * reach, height: 8.5)
                    .rotationEffect(.degrees(-tilt - spread * part), anchor: .leading)
            }
        }
        .offset(x: 5, y: isFolded ? -8 : -3)
        .frame(width: VoiceStyle.wing.width, height: VoiceStyle.wing.height, alignment: .bottomLeading)
        .frame(width: VoiceStyle.wingPlace)
        .accessibilityHidden(true)
    }

    private var isFolded: Bool { if case .folded = pose { true } else { false } }
    private var tilt: Double { isFolded ? 14 : 6 }
    private var level: Double { if case .open(let level) = pose { level } else { 0 } }

    private var spread: Double {
        switch pose {
        case .folded: VoiceStyle.foldedSpread
        case .ready: VoiceStyle.readySpread
        case .open(let level): VoiceStyle.readySpread + (VoiceStyle.fullSpread - VoiceStyle.readySpread) * (reduceMotion ? 0.5 : level)
        }
    }

    private var reach: Double { reduceMotion ? 1 : 0.9 + 0.1 * level }

    private func colour(_ part: Double) -> Color {
        switch pose {
        case .folded: VoiceStyle.restingFeather
        case .ready: VoiceStyle.wakingFeather
        // Amber climbs from the lowest feather up.
        case .open(let level): level > 0.06 + part * 0.72 ? VoiceStyle.livingFeather(part) : VoiceStyle.wakingFeather
        }
    }
}

/// Follows the voice by itself, so that a louder word draws the wing again and nothing around it.
struct LivingWing: View {
    let phase: Voice.Phase
    @ObservedObject var meter: VoiceMeter

    var body: some View {
        Wing(pose: pose)
            .animation(.follow, value: meter.level)
            .animation(.foldWing, value: phase)
    }

    private var pose: Wing.Pose {
        switch phase {
        case .hearing: .open(meter.level)
        case .listening: .ready
        default: .folded
        }
    }
}
