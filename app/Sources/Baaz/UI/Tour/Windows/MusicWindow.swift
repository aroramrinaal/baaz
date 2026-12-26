// Music: a song that waits until Baaz presses play.

import SwiftUI

struct MusicWindow: View {
    var isFront = true
    let playing: Bool

    var body: some View {
        DemoWindow(.music, isFront: isFront) {
            HStack(spacing: 11) {
                cover
                VStack(alignment: .leading, spacing: 5) {
                    Text("Evening raag").font(.system(size: 12.5, weight: .medium)).foregroundStyle(Palette.ink)
                    Capsule().fill(Palette.edge).frame(height: 3)
                        .overlay(alignment: .leading) { Capsule().fill(Palette.ink).frame(width: playing ? 74 : 12) }
                        .animation(.linear(duration: playing ? 6 : 0.2), value: playing)
                }
                Image(systemName: playing ? "pause.fill" : "play.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.white)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Palette.coal))
            }
            .padding(.horizontal, 12)
            .frame(maxHeight: .infinity)
        }
    }

    private var cover: some View {
        Image(systemName: "waveform")
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(Palette.amber)
            .symbolEffect(.variableColor.iterative, isActive: playing)
            .frame(width: 36, height: 36)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Palette.coal))
    }
}
