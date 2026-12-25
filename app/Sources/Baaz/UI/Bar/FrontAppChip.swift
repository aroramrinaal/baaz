// Which app Baaz will act in.

import SwiftUI

struct FrontAppChip: View {
    @ObservedObject private var front = FrontApp.shared

    var body: some View {
        if !front.name.isEmpty {
            HStack(spacing: 7) {
                if let icon = front.icon { Image(nsImage: icon).resizable().frame(width: 20, height: 20) }
                Text(front.name)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: 96)
                    .fixedSize()
            }
            .padding(.leading, 7).padding(.trailing, 11).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Palette.well))
            .help("Baaz acts in the app in front: \(front.name)")
        }
    }
}
