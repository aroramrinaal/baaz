// The card over the bar: what you asked, the steps taken so far, and how it ended.

import SwiftUI

struct TaskCard: View {
    @ObservedObject var model: Model
    let run: Run

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            StepTrail(run: run, asking: model.question != nil)
            if run.isLive, let question = model.question { QuestionView(question: question) { model.answer($0) } }
            if !run.reply.isEmpty { ReplyView(text: run.reply, failed: run.outcome == .failed) }
            TaskFooter(model: model, run: run)
        }
        .padding(18)
        .frame(width: Metrics.barWidth)
        .glass()
        .onHover { model.hoveringCard = $0 }
        .onDisappear { model.hoveringCard = false }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("“\(run.request)”")
                .font(.system(size: 18, weight: .regular, design: .serif))
                .foregroundStyle(Palette.ink)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            QuietButton(symbol: "xmark", help: run.isLive ? "Stop and close" : "Close") { model.dismiss() }
        }
    }
}
