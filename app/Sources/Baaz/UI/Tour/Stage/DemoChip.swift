// The app in front, as the bar names it.

import SwiftUI

struct DemoChip: View {
    let app: DemoApp

    var body: some View {
        HStack(spacing: 7) {
            if let icon = app.icon { Image(nsImage: icon).resizable().frame(width: 20, height: 20) }
            Text(app.name)
                .font(.system(size: 12))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .fixedSize()
                .contentTransition(.opacity)
        }
        .padding(.leading, 7).padding(.trailing, 11).padding(.vertical, 6)
        .inset(radius: 11)
        .animation(.settle, value: app)
    }
}
