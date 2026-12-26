// The pretend screen a scene plays on: an app's window at the top, and the bar on the bottom edge
// with its card over it, the way they stand on the real screen. The pointer goes over everything.

import SwiftUI

struct SceneStage<Window: View, Between: View>: View {
    var bar: DemoBar
    var run: Run?
    @ViewBuilder var window: Window
    /// What floats between the window and the bar, such as the keys being pressed.
    @ViewBuilder var between: Between

    var body: some View {
        ZStack(alignment: .bottom) {
            window
                .frame(maxHeight: .infinity, alignment: .top)
            between.padding(.bottom, TourStyle.barHeight + 27)
            VStack(spacing: TourStyle.gap) {
                if let run { DemoCard(run: run).transition(.rise) }
                bar
            }
            .animation(.rise, value: run == nil)
            .animation(.unfold, value: run?.outcome)
        }
        .frame(width: TourStyle.stage.width, height: TourStyle.stage.height, alignment: .bottom)
    }
}
