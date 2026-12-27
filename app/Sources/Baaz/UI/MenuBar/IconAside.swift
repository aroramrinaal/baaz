// What stands beside the falcon: the voice, a word or two, a sign, and the square that stops.

import SwiftUI

struct IconAside: View {
    let mood: IconMood, meter: VoiceMeter
    let isTight: Bool, isStill: Bool

    var body: some View {
        Group {
            switch mood {
            case .resting: EmptyView()
            case .listening(let isReady): VoiceBars(meter: meter).opacity(isReady ? 1 : 0.45)
            case .finishing: WaitingDots(isStill: isStill)
            case .unheard(let why): word(why, or: "questionmark")
            case .starting: atWork("Starting")
            case .working(let app): atWork(app)
            case .paused: atWork("Paused")
            case .asking: word("Yes or no?", or: "questionmark")
            case .done: sign("checkmark")
            case .failed: sign("exclamationmark")
            case .trouble(let why): word(why, or: "exclamationmark")
            }
        }
        // The old one goes at once, or both would need room for a moment.
        .transition(.asymmetric(insertion: .opacity, removal: .identity))
    }

    /// The pill may be wider than its name needs, and the square is looked for at its end.
    private func atWork(_ text: String) -> some View {
        HStack(spacing: 0) {
            if !isTight, !text.isEmpty { letters(text) }
            Spacer(minLength: 0)
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .frame(width: 8, height: 8)
                .frame(width: 22, height: IconStyle.height)
        }
    }

    @ViewBuilder private func word(_ text: String, or sign: String) -> some View {
        if isTight { self.sign(sign) } else { letters(text) }
    }

    private func letters(_ text: String) -> some View {
        Text(text)
            .font(Font(IconStyle.letters))
            .lineLimit(1)
            .truncationMode(.tail)
            .contentTransition(.opacity)
            .frame(maxWidth: IconStyle.nameWidth, alignment: .leading)
            .fixedSize()
    }

    private func sign(_ name: String) -> some View { Image(systemName: name).font(.system(size: 11, weight: .bold)) }
}
