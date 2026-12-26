// The tour: a scene that plays by itself, a few words under it, and the way on.

import SwiftUI

struct TourView: View {
    var done: () -> Void
    @State private var page = TourPage.opening

    var body: some View {
        VStack(spacing: 0) {
            scene.padding(.top, 38)
            TourWords(page: page).padding(.top, 28)
            Spacer(minLength: 10)
            footer
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(alignment: .top) { sky }
        .animation(.unfold, value: page)
    }

    /// One scene makes way for the next in place, so the stage itself never moves.
    private var scene: some View {
        ZStack {
            switch page {
            case .ask: AskScene().transition(Self.change)
            case .act: ActScene().transition(Self.change)
            case .talk: TalkScene().transition(Self.change)
            }
        }
        .frame(width: TourStyle.stage.width, height: TourStyle.stage.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static let change = AnyTransition.opacity.combined(with: .scale(scale: 0.97)).animation(.smooth(duration: 0.32))

    private var footer: some View {
        HStack(spacing: 8) {
            TourDots(page: $page)
            Spacer()
            if page.next != nil { PillButton(title: "Skip", look: .paper, action: done).transition(.opacity) }
            PillButton(title: page.next == nil ? "Get started" : "Continue", action: onward)
                .keyboardShortcut(.defaultAction)
        }
        .padding(24)
    }

    /// The same hint of amber the next page has at its top.
    private var sky: some View {
        LinearGradient(colors: [Palette.amber.opacity(0.16), Palette.amber.opacity(0)], startPoint: .top, endPoint: .bottom)
            .frame(height: 240)
    }

    private func onward() {
        if let next = page.next { page = next } else { done() }
    }
}
