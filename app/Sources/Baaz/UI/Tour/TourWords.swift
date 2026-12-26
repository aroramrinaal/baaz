// What a page of the tour says: a title and a line or two. The words of one page give way to the next.

import SwiftUI

struct TourWords: View {
    let page: TourPage

    var body: some View {
        VStack(spacing: 9) {
            Text(page.title)
                .font(.system(size: 27, weight: .regular, design: .serif))
                .foregroundStyle(Palette.ink)
            Text(page.words)
                .font(.system(size: 13.5))
                .lineSpacing(2.5)
                .foregroundStyle(Palette.softInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: 372)
        .id(page)
        .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 8)), removal: .opacity.combined(with: .offset(y: -8))))
        .accessibilityElement(children: .combine)
    }
}
