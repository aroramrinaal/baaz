// The words as they are heard. They wrap up to three lines, and after that the end stays in sight and
// the beginning fades away at the top.

import SwiftUI

struct SpokenWords: View {
    let text: String
    @State private var height: CGFloat = 0

    var body: some View {
        Text(text)
            .font(VoiceStyle.font)
            .foregroundStyle(VoiceStyle.said)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { height = $0 }
            .frame(height: height > 0 ? min(height, VoiceStyle.wordsHeight) : nil, alignment: .bottom)
            .clipped()
            .mask {
                LinearGradient(
                    stops: [.init(color: .black.opacity(isCut ? 0 : 1), location: 0), .init(color: .black, location: isCut ? 0.42 : 0)],
                    startPoint: .top, endPoint: .bottom
                )
            }
            .contentTransition(.opacity)
            .animation(.easeOut(duration: 0.12), value: text)
    }

    private var isCut: Bool { height > VoiceStyle.wordsHeight + 1 }
}
