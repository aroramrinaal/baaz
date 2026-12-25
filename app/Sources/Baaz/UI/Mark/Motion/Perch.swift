// Where the falcon sits, as a view: it knows its place on the screen and has the screen's clock.

import AppKit
import SwiftUI

struct Perch: NSViewRepresentable {
    let motion: FalconMotion

    func makeNSView(context: Context) -> PerchView {
        let view = PerchView()
        view.motion = motion
        return view
    }

    func updateNSView(_ view: PerchView, context: Context) {}
}

final class PerchView: NSView {
    weak var motion: FalconMotion?
    private var clock: CADisplayLink?

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        clock?.invalidate()
        clock = nil
        NotificationCenter.default.removeObserver(self)
        guard let window else { motion?.left(self); return }
        let clock = displayLink(target: self, selector: #selector(tick))
        clock.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        clock.add(to: .main, forMode: .common)
        self.clock = clock
        NotificationCenter.default.addObserver(self, selector: #selector(moved), name: NSWindow.didMoveNotification, object: window)
        motion?.landed(on: self)
    }

    var isTicking: Bool {
        get { clock?.isPaused == false }
        set { clock?.isPaused = !newValue }
    }

    /// The middle of the falcon on the screen, with y up as AppKit has it.
    var place: CGPoint? {
        guard let window else { return nil }
        let box = window.convertToScreen(convert(bounds, to: nil))
        return CGPoint(x: box.midX, y: box.midY)
    }

    @objc private func tick(_ clock: CADisplayLink) { motion?.tick(at: clock.targetTimestamp) }
    @objc private func moved() { motion?.stir() }
}
