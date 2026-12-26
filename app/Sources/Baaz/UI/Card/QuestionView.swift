// What Baaz wants to know before it does something that cannot be taken back.

import SwiftUI

struct QuestionView: View {
    let question: Question, answer: (Question.Answer) -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text(question.text)
                .font(.system(size: 13.5))
                .foregroundStyle(Palette.ink)
                .lineLimit(4)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            PillButton(title: question.no, look: .paper) { answer(.no) }
            PillButton(title: question.yes) { answer(.yes) }
        }
        .padding(.leading, 13).padding(.trailing, 9).padding(.vertical, 9)
        .inset(radius: 13, tint: Palette.amber.opacity(0.1))
        .transition(.opacity.animation(.easeOut(duration: 0.22).delay(0.16)))  // once the card has made room
    }
}
