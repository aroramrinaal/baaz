// What is in the way, and the button that fixes it when there is one.

import SwiftUI

struct TroubleCard: View {
    @ObservedObject var model: Model
    let trouble: Trouble

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 15))
                .foregroundStyle(Palette.amber)
            Text(trouble.text)
                .font(.system(size: 13))
                .foregroundStyle(Palette.ink)
                .lineLimit(5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let fix = trouble.fix { PillButton(title: fix == .key ? "Add key" : "Allow") { fix.ask() } }
            QuietButton(symbol: "xmark", help: "Close") { model.trouble = nil }
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .frame(width: Metrics.barWidth)
        .glass()
    }
}
