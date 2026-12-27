// Pressing a button by its name: look, choose, ask if it matters, show where, check again, press once,
// and see whether anything came of it. The brain is asked only when the name does not settle it.

import AppKit

extension LocalRun {
    func press(_ target: Target) async -> StepEnd {
        guard let app = front, let scene = await Reach.shared.look(at: app), !scene.controls.isEmpty, !Task.isCancelled else { return .unsure }
        let pid = app.processIdentifier, place = app.localizedName ?? ""
        guard let control = await choose(target, in: scene, app: place), !Task.isCancelled else { return .unsure }

        // Its exact name was said, and that was the yes; only money, and what a dialog warns of, is asked about. As in Order.names.
        let isNamed = ControlMatch.exact(target, in: scene.controls).count == 1 && !Risky.isAboutMoney(control.label) && !Risky.isAboutMoney(target.full) && !Risky.isRisky(dialog: scene.dialog)
        if !isNamed, Risky.needsYes(control, called: target.full, dialog: scene.dialog) {
            if let no = await confirm(say.mayPress(control.label, in: place)) { return no }
        }
        guard let now = await Reach.shared.current(control, in: pid), front == app, !Task.isCancelled else { return .unsure }
        note("cursorarrow.click", "Click “\(Narrator.short(control.label))”", in: place)
        Overlay.shared.lead(to: now.center, saying: "Clicking \(Narrator.short(control.label))")
        await pause(420)
        let before = await Reach.shared.trace(pid, target: now)
        guard front == app, !Task.isCancelled, await pressOnce(now, in: pid) else { return .unsure }
        return await hasChanged(since: before, scene, now, in: pid) ? .done(say.pressed(control.label)) : .failed(say.pressedNothing(control.label))
    }

    private func choose(_ target: Target, in scene: Scene, app: String) async -> Control? {
        let exact = ControlMatch.exact(target, in: scene.controls)
        if exact.count == 1 { return exact[0] }
        guard !target.exactOnly else { return nil }
        let list = Shortlist(scene, for: target, exact: exact)
        return await Picker.pick(request, target: target.full, from: list, app: app, window: scene.title)
    }

    /// False only when nothing was sent.
    private func pressOnce(_ control: Control, in pid: pid_t) async -> Bool {
        let stopped = Cancelled()
        let outcome = await withTaskCancellationHandler { await Reach.shared.press(control, in: pid, unless: { stopped.now }) } onCancel: { stopped.set() }
        switch outcome {
        case .pressed:
            Overlay.shared.act("click", [control.center], "")
            return true
        case .gone: return false
        case .click(let point):
            guard !Task.isCancelled, let click = hands.aim("click", at: point) else { return false }
            return await hands.carry(click)
        }
    }

    private func hasChanged(since before: Trace?, _ scene: Scene, _ control: Control, in pid: pid_t) async -> Bool {
        if await evidence(since: before, in: pid, target: control) != .same { return true }
        // Something may have changed elsewhere in the window.
        guard let after = await Reach.shared.again(pid) else { return true }
        func signs(_ scene: Scene) -> Set<String> { Set(scene.controls.map { "\($0.role)|\($0.label)|\($0.state)" }) }
        return signs(after) != signs(scene) || after.dialog != scene.dialog
    }
}
