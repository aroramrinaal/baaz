// Words that type themselves, a letter at a time, with the caret after them. The font and the
// colour are the ones around it.

import SwiftUI

struct TypedWords: View {
    let text: String
    /// Seconds for a letter.
    var every = 0.045
    @State private var shown = 0
    @Environment(\.isHeldStill) private var isHeldStill

    var body: some View {
        HStack(spacing: 1.5) {
            Text(text.prefix(shown)).lineLimit(1)
            Capsule().fill(Palette.amber).frame(width: 1.5, height: 16)
        }
        .task(id: text) {
            shown = isHeldStill ? text.count : 0
            while shown < text.count, (try? await Task.sleep(for: .seconds(every))) != nil { shown += 1 }
        }
    }
}
