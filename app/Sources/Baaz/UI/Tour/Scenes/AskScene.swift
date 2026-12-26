// The first scene: a desk with three apps on it. ⌥Space opens the bar, and Baaz does three small jobs
// one after the other, each in its own app. What it has done stays there until the scene starts over.

import SwiftUI

struct AskScene: View {
    enum Beat: SceneBeat {
        case resting, keys, pressed
        case listAsked, listReached, listDone
        case chaiAsked, chaiDone
        case musicAsked, musicReached, musicDone
        case folding

        var lasts: Double {
            switch self {
            case .resting: 0.7
            case .keys: 0.5
            case .pressed: 0.4
            case .listAsked, .chaiAsked, .musicAsked: 1.9
            case .listReached, .musicReached: 0.9
            case .listDone, .chaiDone: 1.7
            case .musicDone: 3.2
            case .folding: 0.8
            }
        }

        static let still = Beat.musicDone
    }

    @State private var beat = Beat.resting

    var body: some View {
        SceneStage(bar: DemoBar(look: look, app: front.app)) {
            desk
        } between: {
            KeyCaps(isDown: beat == .pressed)
                .padding(12)
                .demoGlass(radius: 18)
                .opacity(beat == .keys || beat == .pressed ? 1 : 0)
                .scaleEffect(beat < .keys ? 0.92 : 1)
                .animation(.settle, value: beat)
        }
        .overlay {
            DemoPointer(spot: spot, isShown: isPointing, clicks: clicks, saying: beat == .musicReached ? "Clicking “Play”" : "")
        }
        .plays($beat)
    }

    private var desk: some View {
        ZStack(alignment: .topLeading) {
            ForEach(AskJob.allCases, id: \.self) { job in
                window(of: job)
                    .frame(width: job.place.width, height: job.place.height)
                    .offset(x: job.place.minX, y: job.place.minY)
                    .zIndex(job == front ? 1 : 0)
            }
        }
        .frame(width: TourStyle.stage.width, height: TourStyle.stage.height, alignment: .topLeading)
    }

    @ViewBuilder private func window(of job: AskJob) -> some View {
        switch job {
        case .list: NotesWindow(isFront: job == front, added: beat >= .listDone && beat < .folding ? job.result : nil)
        case .chai: CalendarWindow(isFront: job == front, added: beat >= .chaiDone && beat < .folding ? job.result : nil)
        case .music: MusicWindow(isFront: job == front, playing: beat >= .musicDone && beat < .folding)
        }
    }

    /// The job Baaz is on. Its app is the one in front.
    private var front: AskJob { beat >= .musicAsked ? .music : beat >= .chaiAsked ? .chai : .list }

    private var isPointing: Bool { [.listReached, .listDone, .musicReached, .musicDone].contains(beat) }
    private var clicks: Int { beat >= .musicDone ? 2 : beat >= .listDone ? 1 : 0 }

    /// The pointer sets out from the bar, where the request was.
    private var spot: CGPoint { isPointing ? front.spot ?? Self.start : Self.start }
    private static let start = CGPoint(x: 216, y: 330)

    private var look: DemoBar.Look {
        switch beat {
        case .resting, .keys, .pressed, .folding: .folded
        case .listAsked, .chaiAsked, .musicAsked: .asking(front.request)
        case .listReached, .listDone, .chaiDone, .musicReached: .working(front.doing)
        case .musicDone: .asking("")
        }
    }
}
