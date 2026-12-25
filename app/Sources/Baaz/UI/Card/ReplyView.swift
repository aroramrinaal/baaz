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
            .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(failed ? Palette.alarm.opacity(0.08) : Palette.well))
            .transition(.opacity.combined(with: .offset(y: 6)))
    }
}
