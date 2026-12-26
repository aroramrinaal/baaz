// The user comes first: when they touch the Mac or begin to talk, Baaz lets go of everything at once, and
// goes on from what it then sees. Nothing is held up while a question is open, since nothing moves then,
// and yes, no and "ruko" have to get through.

import AppKit

extension Model {
    func watchUser() {
        userWatch = UserWatch { [weak self] touch, point in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.userDid(touch, at: point) } }
        }
    }

    /// Only while there is something to stop or to hold up.
    func watchWhileBusy() { userWatch?.isOn = busy || voicePhase != .idle }

    func userDid(_ touch: UserWatch.Touch, at point: CGPoint) {
        if touch == .esc { return stop() }
        guard busy, question == nil else { return }
        // Baaz's own bar and card are where one talks to it.
        if touch == .key ? NSApp.keyWindow != nil : Self.isOnBaaz(point) { return }
        // A rule is done in a moment, wherever the pointer goes meanwhile.
        if local != nil, touch == .pointer { return }
        hold(touch == .key ? .keys : .hand, "\(touch)")
        guard touch != .key else { return }
        stillTurn += 1
        let mine = stillTurn
        // Of a click and a move after it, the longer rest counts.
        stillAt = max(stillAt, Clock.ms() + Brakes.rest(after: touch) * 1000)
        after(milliseconds: stillAt - Clock.ms()) { if mine == $0.stillTurn { $0.letGo(.hand) } }
    }

    func hold(_ reason: Brakes.Reason, _ why: String = "") {
        guard busy, question == nil else { return }
        guard brakes.hold(reason) else { return }
        Diary.note("PAUSE \(reason) \(why)")
        // The local steps wait by themselves; see waitWhileHeld.
        if local == nil { session?.pause() } else { hands?.loosen {} }
        Overlay.shared.rest()
    }

    func letGo(_ reason: Brakes.Reason) {
        let used = brakes.wasUsed
        guard brakes.release(reason) else { return }
        goOn(used: used)
    }

    /// The button, "carry on", or a new request.
    func carryOn() {
        guard brakes.isOn else { return }
        let used = brakes.wasUsed
        brakes = Brakes()
        goOn(used: used)
    }

    private func goOn(used: Bool) {
        stillAt = 0
        Diary.note("GO ON")
        if busy { Overlay.shared.working(true) }
        session?.carryOn(used: used)
    }

    /// The task is over.
    func dropBrakes() {
        guard brakes.isOn else { return }
        brakes = Brakes()
        stillAt = 0
        session?.carryOn(used: false)
    }

    /// For the local steps, which have no brain to wait: true when they were held up.
    func waitWhileHeld() async -> Bool {
        var waited = false
        while brakes.isOn, !Task.isCancelled {
            waited = true
            try? await Task.sleep(for: .milliseconds(50))
        }
        return waited
    }

    var pauseText: String? {
        guard busy, brakes.isOn else { return nil }
        return brakes.reasons.contains(.keys) ? "Paused while you type" : brakes.reasons.contains(.hand) ? "Paused while you use the Mac" : "Paused"
    }

    private static func isOnBaaz(_ point: CGPoint) -> Bool {
        guard let top = NSScreen.screens.first?.frame.maxY else { return false }
        let point = CGPoint(x: point.x, y: top - point.y)
        return NSApp.windows.contains { $0.isVisible && !$0.ignoresMouseEvents && $0.frame.contains(point) }
    }

    private func after(milliseconds: Double, _ act: @escaping @MainActor (Model) -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + milliseconds / 1000) { [weak self] in
            MainActor.assumeIsolated { if let self { act(self) } }
        }
    }
}

/// What is said to hold Baaz up, and to let it go on. They count only while it is at work.
enum PauseWords {
    static func isWait(_ text: String) -> Bool { waits.contains(plain(text)) }
    static func isGoOn(_ text: String) -> Bool { goOns.contains(plain(text)) }

    private static func plain(_ text: String) -> String {
        Politeness.strip(Politeness.withoutOpening(Word.split(text))).map(\.plain).joined(separator: " ")
    }
    private static func lines(_ text: String) -> Set<String> { Set(text.split(separator: ",").map { plain(String($0)) }) }
    private static let waits = lines("wait, wait wait, hold on, one second, one sec, one minute, just a second, just a minute, wait a second, wait a minute, pause, pause karo, ek minute, ek second, ek minute ruko, ek second ruko, thoda ruko, एक मिनट, एक सेकंड, एक मिनट रुको")
    private static let goOns = lines("go on, carry on, continue, continue karo, resume, keep going, go ahead, chalo, chalte raho, aage badho, aage chalo, jaari rakho, karte raho, haan karo, ab karo, आगे बढ़ो, जारी रखो, चलो, करते रहो, चलते रहो")
}
