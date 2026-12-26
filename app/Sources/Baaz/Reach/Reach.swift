// The accessibility side of Baaz: looking at the app in front, pressing, and noticing what changed.
// Other apps answer when they like, so all of it runs on one queue of its own, never on the main thread.

import AppKit
import ApplicationServices

final class Reach: @unchecked Sendable {
    static let shared = Reach()
    let queue = DispatchQueue(label: "reach", qos: .userInitiated)
    private(set) lazy var web = WebWake(queue: queue)

    func ask<Answer>(_ work: @escaping () -> Answer) async -> Answer {
        await withCheckedContinuation { waiting in queue.async { waiting.resume(returning: work()) } }
    }

    /// The controls of an app. A page that was only just asked for gets up to two seconds to appear.
    func look(at app: NSRunningApplication, detailed: Bool = false) async -> Scene? {
        let pid = app.processIdentifier
        let woken = await ask { self.web.wake(app) }
        var scene = await ask { ControlWalk.scene(of: pid, detailed: detailed) }
        guard woken else { return scene }
        var before = -1
        for _ in 0..<10 where !Task.isCancelled {
            if let scene, scene.hasPage, scene.controls.count == before { break }
            before = scene?.controls.count ?? -1
            try? await Task.sleep(for: .milliseconds(200))
            scene = await ask { ControlWalk.scene(of: pid, detailed: detailed) }
        }
        return scene
    }

    func press(_ control: Control, in pid: pid_t, unless isCancelled: @escaping () -> Bool) async -> Presser.Outcome {
        await ask { isCancelled() ? .gone : Presser.press(control, pid: pid) }
    }

    func current(_ control: Control, in pid: pid_t) async -> Control? { await ask { Presser.again(control, pid: pid) } }

    func trace(_ pid: pid_t, on hit: AXUIElement? = nil, target: Control? = nil) async -> Trace? {
        await ask { Trace.take(pid, on: hit, target: target) }
    }

    func hit(_ pid: pid_t, at point: CGPoint) async -> AXUIElement? { await ask { Trace.hit(pid, at: point) } }

    /// A page that sleeps cannot say where the caret is, so it is woken first.
    func typingPlace(in app: NSRunningApplication) async -> TypingPlace {
        let pid = app.processIdentifier
        var place = await ask { TypingPlace.now(pid) }
        guard place == .other, await ask({ self.web.wake(app) }) else { return place }
        for _ in 0..<8 where place == .other && !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(200))
            place = await ask { TypingPlace.now(pid) }
        }
        return place
    }

    /// What a dialog in front says, from a very short look.
    func dialog(in pid: pid_t) async -> String { await ask { ControlWalk.scene(of: pid, within: 300)?.dialog ?? "" } }

    func again(_ pid: pid_t) async -> Scene? { await ask { ControlWalk.scene(of: pid) } }

    func windowFrame(of pid: pid_t) async -> CGRect? {
        await ask { AXRead.window(of: AXRead.app(pid)).flatMap { AXRead.frame(AXRead.values($0, ["AXPosition", "AXSize"])) } }
    }

    /// Presses the window's own close button, since ⌘W closes only a tab in many apps.
    func closeWindow(of pid: pid_t, unless isCancelled: @escaping () -> Bool) async -> Bool {
        await ask {
            guard !isCancelled(), let window = AXRead.window(of: AXRead.app(pid)), let button = AXRead.element(AXRead.value(window, "AXCloseButton")) else { return false }
            let answer = AXUIElementPerformAction(button, "AXPress" as CFString)
            return answer == .success || answer == .cannotComplete
        }
    }

    /// Lets the apps that were asked for their pages stop describing them.
    func rest() { queue.async { self.web.sleepAll() } }

    /// The same before Baaz quits, but no longer than a moment.
    func restNow() { let done = DispatchSemaphore(value: 0); queue.async { self.web.sleepAll(); done.signal() }; _ = done.wait(timeout: .now() + 1) }
}
