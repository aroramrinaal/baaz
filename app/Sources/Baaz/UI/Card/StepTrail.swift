// The last few moves on a line, and after them where things stand: working, done, stopped, failed.
// The agent decides one move at a time, so there are no future steps to show.

import SwiftUI

struct StepTrail: View {
    let run: Run
    var asking = false
    private static let most = 4

    var body: some View {
        let moves = Array(run.moves.suffix(Self.most))
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(moves.enumerated()), id: \.element.id) { place, move in
                StepNode(kind: .move(move), first: place == 0, last: false)
                    .transition(.opacity.combined(with: .scale(scale: 0.8)))
            }
            StepNode(kind: asking ? .ask : .head(run.outcome), first: moves.isEmpty, last: true)
        }
        .animation(.settle, value: run.moves)
        .animation(.settle, value: run.outcome)
        .geometryGroup()  // the trail rides with its card, and only its own steps move by themselves
    }
}
