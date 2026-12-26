// Where you are in the tour: a dot for each page, the one you are on drawn long. A dot takes you to its page.

import SwiftUI

struct TourDots: View {
    @Binding var page: TourPage

    var body: some View {
        HStack(spacing: 6) {
            ForEach(TourPage.allCases) { one in
                Button { page = one } label: {
                    Capsule()
                        .fill(one == page ? Palette.ink : Palette.thread)
                        .frame(width: one == page ? 18 : 6, height: 6)
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(Pressable())
                .accessibilityLabel(one.title)
                .accessibilityAddTraits(one == page ? .isSelected : [])
            }
        }
        .animation(.settle, value: page)
    }
}
