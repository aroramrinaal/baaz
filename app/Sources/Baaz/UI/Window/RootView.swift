// The bar with its cards above it, held to the bottom of the window.

import SwiftUI

struct RootView: View {
    @ObservedObject var model: Model

    var body: some View {
        VStack(spacing: Metrics.gap) {
            if let trouble = model.trouble { TroubleCard(model: model, trouble: trouble).transition(rise) }
            if let run = model.run { TaskCard(model: model, run: run).transition(rise) }
            BarView(model: model)
        }
        .padding(Metrics.margin)
        .fixedSize()
        .onGeometryChange(for: CGSize.self, of: { $0.size }) { Panel.fit($0) }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .animation(.unfold, value: model.expanded)
        .animation(.unfold, value: model.run?.began)
        .animation(.unfold, value: model.run?.outcome)
        .animation(.unfold, value: model.trouble)
        .animation(.settle, value: model.busy)
        .animation(.settle, value: model.composing)
    }

    private var rise: AnyTransition { .opacity.combined(with: .scale(scale: 0.92, anchor: .bottom)).combined(with: .offset(y: 14)) }
}
