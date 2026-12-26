// What the welcome window shows: the tour first, if there is one, then what Baaz needs.
// The second page is in the window from the start and decides its size, so the window keeps its
// shape when the tour hands over to it.

import SwiftUI

struct WelcomeFlow: View {
    var start: () -> Void
    @State private var touring: Bool

    init(touring: Bool, start: @escaping () -> Void) {
        self.start = start
        _touring = State(initialValue: touring)
    }

    var body: some View {
        WelcomeView(isUp: !touring, start: start)
            .opacity(touring ? 0 : 1)
            .offset(x: touring ? 26 : 0)
            .disabled(touring)
            .accessibilityHidden(touring)
            .overlay {
                if touring { TourView { touring = false }.transition(.opacity.combined(with: .offset(x: -26))) }
            }
            .background { Palette.film.background(.white.opacity(0.5)).background { Frost() }.ignoresSafeArea() }
            .animation(.smooth(duration: 0.42), value: touring)
    }
}
