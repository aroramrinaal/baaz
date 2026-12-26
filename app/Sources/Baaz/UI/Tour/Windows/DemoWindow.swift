// An app's window as the tour draws it: a white sheet with the three dots and what the app has in
// its title bar. The one in front stands higher than the others.

import SwiftUI

struct DemoWindow<Toolbar: View, Content: View>: View {
    var isFront = true
    @ViewBuilder var toolbar: Toolbar
    @ViewBuilder var content: Content

    var body: some View {
        let sheet = RoundedRectangle(cornerRadius: 14, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { _ in Circle().fill(.black.opacity(isFront ? 0.2 : 0.1)).frame(width: 8, height: 8) }
                }
                toolbar
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 34, maxHeight: 34, alignment: .leading)
            .background(Palette.well)
            content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background { sheet.fill(.white.opacity(0.95)) }
        .clipShape(sheet)
        .overlay { sheet.strokeBorder(Palette.edge) }
        .shadow(color: .black.opacity(isFront ? 0.2 : 0.09), radius: isFront ? 14 : 7, y: isFront ? 7 : 3)
        .animation(.settle, value: isFront)
    }
}

extension DemoWindow where Toolbar == DemoTitle {
    init(_ app: DemoApp, isFront: Bool = true, @ViewBuilder content: () -> Content) {
        self.init(isFront: isFront, toolbar: { DemoTitle(app: app) }, content: content)
    }
}

/// An app's icon and name in its title bar.
struct DemoTitle: View {
    let app: DemoApp

    var body: some View {
        HStack(spacing: 5) {
            if let icon = app.icon { Image(nsImage: icon).resizable().frame(width: 18, height: 18) }
            Text(app.name).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Palette.ink)
        }
    }
}

extension AnyTransition {
    /// A window opening.
    static let opens = AnyTransition.opacity.combined(with: .scale(scale: 0.95, anchor: .center))
}
