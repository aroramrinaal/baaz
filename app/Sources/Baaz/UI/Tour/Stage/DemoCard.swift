// The card over the bar as the tour shows it: what was asked, the real trail of steps, and the reply.

import SwiftUI

struct DemoCard: View {
    let run: Run

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("“\(run.request)”")
                .font(.system(size: 16, weight: .regular, design: .serif))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            StepTrail(run: run)
            if !run.reply.isEmpty { ReplyView(text: run.reply, failed: run.outcome == .failed) }
        }
        .padding(16)
        .frame(width: TourStyle.stage.width)
        .demoGlass()
    }
}
