// What Baaz tells you at the end. It can be selected and copied.

import SwiftUI

struct ReplyView: View {
    let text: String, failed: Bool

    var body: some View {
        Text(text)
            .font(.system(size: 13.5))
            .lineSpacing(2)
            .foregroundStyle(Palette.ink)
            .textSelection(.enabled)
            .lineLimit(14)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 13).padding(.vertical, 11)
            .inset(radius: 13, tint: failed ? Palette.alarm.opacity(0.08) : Palette.well)
            .transition(.opacity.animation(.easeOut(duration: 0.22).delay(0.16)))  // once the card has made room
    }
}
