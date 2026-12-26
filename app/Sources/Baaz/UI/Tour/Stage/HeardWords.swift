// Words as they are heard: one after the other, the way they come back while you talk.

import SwiftUI

struct HeardWords: View {
    let text: String
    /// Seconds for a word.
    var every = 0.3
    @State private var shown = 0
    @Environment(\.isHeldStill) private var isHeldStill

    private var words: [Substring] { text.split(separator: " ") }

    var body: some View {
        Text(words.prefix(max(1, shown)).joined(separator: " "))
            .font(TourStyle.font)
            .foregroundStyle(Palette.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentTransition(.opacity)
            .animation(.easeOut(duration: 0.12), value: shown)
            .task(id: text) {
                shown = isHeldStill ? words.count : 1
                while shown < words.count, (try? await Task.sleep(for: .seconds(every))) != nil { shown += 1 }
            }
    }
}
