// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// A note the agent leaves on the screen. It stays until it is closed.

import SwiftUI

struct NoteView: View {
    let text: String, close: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: 300, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            QuietButton(symbol: "xmark", help: "Close", action: close)
        }
        .padding(.leading, 14).padding(.trailing, 9).padding(.vertical, 9)
        .glass(radius: 16, lift: 5)
        .padding(10)
    }
}
