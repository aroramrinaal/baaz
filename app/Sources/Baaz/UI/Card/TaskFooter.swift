// Under the trail: how long it took, how many steps, and how fast the model answers.
// Stopping is the bar's job, so there is one Stop and it is always in the same place.

import SwiftUI

struct TaskFooter: View {
    @ObservedObject var model: Model
    let run: Run

    var body: some View {
        HStack(spacing: 14) {
            TimelineView(.periodic(from: run.began, by: 1)) { timeline in
                fact("clock", run.elapsed(at: timeline.date))
            }
            if run.count > 0 { fact("point.topleft.down.to.point.bottomright.curvepath", run.count == 1 ? "1 step" : "\(run.count) steps") }
            if !model.timing.isEmpty { fact("bolt.fill", model.timing).help("How long the model’s last answer took") }
        }
    }

    private func fact(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: symbol).font(.system(size: 9))
            Text(text).font(.system(size: 11.5)).monospacedDigit()
        }
        .foregroundStyle(Palette.softInk)
    }
}
