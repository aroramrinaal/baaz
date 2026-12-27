// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// One connection to the brain: a screenshot every 100 ms while working, actions down to the hands.
// Actions are carried out in order; one counts as done once the hands have got through all of it.
// The action's text is sent whole as it grows; each piece goes to the gate as soon as it is complete,
// and waits there for the ones before it. While the gate looks or asks, no screenshots are sent.
// With a screenshot goes the number of the list of controls that belongs to it; see Lister.

import Foundation

final class Session: @unchecked Sendable {
    nonisolated(unsafe) static var every = 100.0

    var onReady: (() -> Void)?
    /// `name` tells what a number in the text stands for.
    var onAction: ((_ number: Int, _ text: String, _ final: Bool, _ name: @escaping (Int) -> String?) -> Void)?
    /// The brain takes a second look before it goes on.
    var onChecking: ((_ number: Int) -> Void)?
    var onTurn: (([String: Any]) -> Void)?
    var onError: ((String) -> Void)?
    var onClosed: (() -> Void)?
    /// The user did not allow an action, and the session has stopped.
    var onRefused: ((Question.Answer) -> Void)?

    private let link: Link, eyes: Eyes
    let hands: Hands
    let ask: @MainActor (Question) async -> Question.Answer
    private let line = GateLine()
    private lazy var gate = makeGate()
    private var gates = 0
    private let queue = DispatchQueue(label: "session", qos: .userInteractive)
    private var timer: DispatchSourceTimer?

    private struct Act {
        var reader = RilReader()
        var used = 0
        var bad = false
        var final = false
    }
    private var acts: [Int: Act] = [:]
    private var order = 1
    private var acted = 0
    private var frames = 0
    private var stillness = Stillness()
    private lazy var lister = Lister(queue: queue) { [weak self] in self?.tell($0) }
    private var working = false
    private var checking = false
    private var closed = false
    /// Set at once, from any thread, so that nothing that was on its way still gets through.
    private var stopping: Bool {
        get { lock.lock(); defer { lock.unlock() }; return isStopping }
        set { lock.lock(); isStopping = newValue; lock.unlock() }
    }
    private var isStopping = false
    /// From the moment the user takes over until the brain has answered and they have let go again.
    private var pausing: Bool {
        get { lock.lock(); defer { lock.unlock() }; return isPausing }
        set { lock.lock(); isPausing = newValue; lock.unlock() }
    }
    private var isPausing = false
    private var brainPaused = false, goesOn: Bool?
    /// The act that is writing to the calendar; it cannot be broken off, and reports by itself.
    private var writing: Int?
    /// The state of the clipboard when the user last asked for something.
    private var clipboard = Clipboard.count
    /// The last act of which anything was carried out.
    private var begun = 0
    /// A step of several parts is under way.
    private(set) var isInWhole: Bool {
        get { lock.lock(); defer { lock.unlock() }; return inWhole }
        set { lock.lock(); inWhole = newValue; lock.unlock() }
    }
    private var inWhole = false
    private let lock = NSLock()

    init(link: Link, eyes: Eyes, hands: Hands, ask: @escaping @MainActor (Question) async -> Question.Answer) {
        self.ask = ask
        self.link = link
        self.eyes = eyes
        self.hands = hands
    }

    func start() {
        link.onMessage = { [weak self] message in self?.queue.async { self?.receive(message) } }
        link.onClosed = { [weak self] in self?.queue.async { self?.lost() } }
        link.open()
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: queue)
        timer.schedule(deadline: .now() + .milliseconds(50), repeating: .microseconds(Int(Session.every * 1000)), leeway: .nanoseconds(0))
        timer.setEventHandler { [weak self] in self?.tick() }
        timer.resume()
        self.timer = timer
    }

    /// `request` is all that the user asked for, when `text` is only what is left of it.
    func say(_ text: String, request: String) {
        SystemQuestions.stepBack()
        Reach.shared.wakeFront()
        let inTerminal = AppHabits.isTerminal(SystemQuestions.front?.bundleIdentifier ?? "")
        queue.async {
            self.gate.hear(request, alsoBefore: self.working, inTerminal: inTerminal)
            self.working = true
            self.clipboard = Clipboard.count
            self.lister.forget()  // the user may have gone somewhere else since
            self.look(skipIfBusy: false)
            self.link.send(["type": "say", "text": text, "tongue": Tongue.guess(request).name])
        }
    }

    func stop() {
        stopping = true
        isInWhole = false
        drop()
        queue.async {
            self.drop()  // for what came in meanwhile
            self.gate = self.makeGate()
            self.working = false
            self.checking = false
            self.pausing = false
            self.goesOn = nil
            self.acts = [:]
            self.link.send(["type": "stop"])
        }
    }

    /// Lets go at once. What was waiting is not carried out any more, and the brain is told.
    func pause() {
        // It may be about to go on; then it has to be held anew.
        guard !pausing else { return queue.async { if self.pausing { self.goesOn = nil } else { self.pause() } } }
        pausing = true
        hands.drop()
        queue.async {
            self.brainPaused = false
            self.goesOn = nil
            let gate = self.gate
            self.line.add { gate.wasTakenOver() }
            self.link.send(["type": "pause"])
        }
    }

    /// `used`: the user did something on the Mac, so things may stand differently.
    func carryOn(used: Bool) {
        queue.async {
            guard self.pausing else { return }
            self.goesOn = used
            self.tryGoingOn()
        }
    }

    private func tryGoingOn() {
        guard brainPaused, let used = goesOn else { return }
        goesOn = nil
        pausing = false
        checking = false
        lister.forget()
        link.send(["type": "carry_on", "used": used])
        look(skipIfBusy: false)
    }

    /// The brain has stopped after act `last`; whatever of it was not done by now never will be. Of one that
    /// was begun nothing is said: the screen shows it, and "not carried out" would have it done twice.
    private func brainHasPaused(after last: Int) {
        if last > max(acted, begun), last != writing { link.send(["type": "error", "act": last, "error": "the user took over before it was carried out"]) }
        acts = [:]
        order = max(order, last + 1)
        acted = max(acted, last)
        brainPaused = true
        tryGoingOn()
    }

    private func drop() {
        line.drop()
        hands.drop()
    }

    private func makeGate() -> Gate {
        gates += 1
        let mine = gates  // what an older gate still reports is thrown away
        return Gate(senses: .live(link: link, hands: hands, onHold: { [weak self] checking in
            self?.queue.async { if let self, self.gates == mine { self.checking = checking } }
        }, isInside: { [weak self] in self?.isInWhole ?? false }, ask: ask))
    }

    func close() {
        drop()
        queue.async {
            self.closed = true
            self.timer?.cancel()
            self.timer = nil
            self.link.close()
        }
    }

    private func tick() {
        if !closed, working, !checking, !pausing { look(skipIfBusy: true) }
    }

    private func look(skipIfBusy: Bool) {
        if skipIfBusy, link.waiting > 0 { return }
        stillness.take(eyes.picture)
        guard let jpeg = eyes.look() else { return }
        var header: [String: Any] = ["n": frames, "t": Clock.ms(), "acted": acted, "changed": stillness.hasChanged, "moving": stillness.isMoving, "copied": Clipboard.count != clipboard]
        let list = lister.current(acted: acted, stillness)
        if let id = list.id { header["controls"] = id }
        header["reading"] = list.isReading
        if lister.isLoading { header["loading"] = true }
        if let p = eyes.pointer() { header["pointer"] = [p.0, p.1] }
        link.send(frame: header, jpeg: jpeg)
        frames += 1
    }

    /// Goes out before the first screenshot that names it.
    private func tell(_ listing: Listing) {
        if !listing.asking.isEmpty { eyes.hide(listing.asking) }
        let area = eyes.area
        guard !closed, area.width > 1, area.height > 1 else { return }
        link.send(listing.message { ((Int(($0.x - area.minX) / area.width * 999)), Int(($0.y - area.minY) / area.height * 999)) })
    }

    private func receive(_ message: [String: Any]) {
        switch message["type"] as? String {
        case "hello":
            if let u = message["units"] as? [Double], u.count == 2 { hands.units = (u[0], u[1]) }
            onReady?()
        case "action":
            guard let n = message["n"] as? Int, let text = message["text"] as? String else { return }
            action(n, text, final: message["final"] as? Bool ?? false, on: (message["list"] as? Int).flatMap(lister.listing))
        case "checking":
            Diary.note("#\(message["n"] ?? "") second look")
            if let n = message["n"] as? Int { onChecking?(n) }
        case "checked": Diary.note("#\(message["n"] ?? "") second look says \(message["verdict"] ?? "") \(message["text"] ?? "")")
        case "turn":
            if message["resting"] as? Bool == true { working = false }
            Diary.note("#\(message["n"] ?? "") model took \(message["model_ms"] ?? "") ms, the first word \(message["model_first_ms"] ?? "")")
            onTurn?(message)
        case "paused": brainHasPaused(after: message["n"] as? Int ?? order - 1)
        case "stopped":
            stopping = false
            order = (message["n"] as? Int ?? order - 1) + 1
        case "error":
            working = false
            Diary.note("ERROR \(message["code"] ?? "") \(message["message"] ?? "")")
            onError?(message["message"] as? String ?? "The brain reported an error")
        default: break
        }
    }

    private func action(_ n: Int, _ text: String, final: Bool, on list: Listing?) {
        guard !stopping, !pausing, n >= order else { return }
        var act = acts[n] ?? Act()
        let grew = text.count > act.used
        if grew {
            let steps = act.reader.feed(text.dropFirst(act.used))
            act.used = text.count
            for written in steps where !act.bad {
                let step = Numbers.mended(written) { list?.control($0) != nil }
                if let problem = Hands.problem(Numbers.checked(step)) {
                    act.bad = true
                    link.send(["type": "error", "act": n, "error": problem])
                    continue
                }
                let gate = gate, ticket = hands.ticket
                line.add { [weak self] in await self?.carryOut(step, act: n, on: list, through: gate, ticket: ticket) }
            }
        }
        if final, !act.final { Diary.note("#\(n) \(Diary.quiet(text))") }
        if grew || (final && !act.final) { onAction?(n, text, final) { list?.name($0) } }
        if final { act.final = true }
        acts[n] = act
        if final, !text.contains("«noop!") { stillness.acted() }
        finish()
    }

    private func finish() {
        while let act = acts[order], act.final {
            let n = order
            order += 1
            acts[n] = nil
            let ticket = hands.ticket
            line.add { [weak self] in
                guard let self, let done = await self.hands.carry(.event("noop", [], []), ticket: ticket) else { return }
                self.queue.async { self.acted = max(self.acted, n) }
                self.link.send(["type": "did", "act": n, "done": done])
            }
        }
    }

    private func carryOut(_ written: Step, act: Int, on list: Listing?, through gate: Gate, ticket: Int) async {
        let start = Clock.ms()
        guard ticket == hands.ticket else { return }  // the user has taken over since
        if case .event("open", let what, _) = written, let path = what.first, path.hasPrefix("~/") || path.hasPrefix("/") {
            hold(act)
            defer { letGo(act) }
            await open(path: path, act: act, through: gate, ticket: ticket) { [self] outcome in
                if ticket == hands.ticket, !Task.isCancelled { report(outcome, act: act, since: start, gate) }
            }
            return
        }
        if case .event("open", let what, _) = written {
            if !gate.mayUseTerminal, let app = await AppShelf.shared.ready().find(what.first ?? ""), AppHabits.isTerminal(app.id), !Self.names(app, in: gate) {
                return report(.skipped("the user did not ask for a terminal; do it in the apps, or end with fail! and say what does not work"), act: act, since: start, gate)
            }
            let problem = await Opener.open(what.first ?? "")
            guard !Task.isCancelled else { return }
            report(problem.map { .skipped($0) } ?? .done(Clock.ms()), act: act, since: start, gate)
            return
        }
        if case .event(let name, let given, _) = written, AgendaStep.names.contains(name) {
            await agenda(name, given, act: act, saying: gate.say, gate)
            return
        }
        if case .event(let name, let given, _) = written, Self.wholeSteps.contains(name) {
            hold(act)
            await whole(name, given, act: act, on: list, through: gate, ticket: ticket)
            letGo(act)
            return
        }
        if case .event("menu", let path, _) = written {
            switch await Reach.shared.ask({ MenuPath.find(path.first ?? "") }) {
            case .trouble(let why): report(.skipped(why), act: act, since: start, gate)
            case .item(let item, _, let point): report(await gate.pass(Reach.shared.direct(menu: item), at: point, act: act, ticket: ticket), act: act, since: start, gate)
            }
            return
        }
        if case .event("fill", let what, _) = written {
            await fill(what, act: act, on: list, through: gate, ticket: ticket)
            return
        }
        for number in Numbers.numbers(in: written) { Diary.note("   #\(number) is \(list?.control(number).map { "\($0.kind) “\($0.label)” \($0.layer) \($0.frame)" } ?? "unknown")") }
        if let icon = dockIcon(under: written, on: list) {
            report(.skipped("that place is the icon of \(icon) in the Dock. If you mean something in the Dock, use its number from the list; for an app use open! or quit!"), act: act, since: start, gate)
            return
        }
        if case .event("click", _, _) = written, let control = Numbers.numbers(in: written).first.flatMap({ list?.control($0) }), control.isGreyed {
            let why = control.note.isEmpty ? "" : " It says: “\(control.note)”"
            return report(.skipped("“\(control.title)” is greyed out, so it cannot be changed here.\(why) Go on with the rest, and tell the user in the end"), act: act, since: start, gate)
        }
        if case .event(let name, _, let holding) = written, name == "double" || name == "click", holding.isEmpty, let list, let file = Numbers.numbers(in: written).first.flatMap(list.control), file.isFile {
            if name == "click" {
                let outcome = await choose(file, in: list.pid, act: act, through: gate, ticket: ticket)
                if case .done = outcome { tell(act, "“\(file.title)” is selected now, not opened; double! opens it.") }
                return report(outcome, act: act, since: start, gate)
            }
            let outcome = await openFile(file, in: list.pid, act: act, through: gate, ticket: ticket)
            guard case .skipped = outcome else { return report(outcome, act: act, since: start, gate) }
            gate.forgive()  // a real double click may still do
        }
        if case .event("click", _, let holding) = written, holding.isEmpty, let list, let tab = Numbers.numbers(in: written).first.flatMap(list.control), tab.layer == TabStrip.layer {
            // The model took the tab "Boat trip" for the menu "Trips" in the page, again and again.
            guard tab.state != "1" else { return report(.skipped("“\(tab.title)” is the tab of the browser that shows already, so there is nothing to press on it. Something of that name in the page itself: find! with its exact words puts the pointer on it"), act: act, since: start, gate) }
            // Pressed directly: a tab hardly wider than its button would be closed by a click.
            return report(await gate.pass(Reach.shared.pressing(tab, in: list.pid), at: tab.center, act: act, ticket: ticket), act: act, since: start, gate)
        }
        guard let step = await placed(written, on: list) else {
            Diary.note("#\(act) NOT done (its control is gone)")
            link.send(["type": "error", "act": act, "error": Self.missing(written, on: list)])
            return
        }
        if case .event("click", _, let holding) = step, holding.isEmpty, let list, let control = Numbers.numbers(in: written).first.flatMap(list.control),
           let point = hands.places("click", Self.arguments(step)).first, let direct = await Reach.shared.direct(control, in: list.pid, at: point) {
            Diary.note("   covered by another window, so pressed directly")
            report(await gate.pass(direct, at: point, act: act, ticket: ticket), act: act, since: start, gate)
            return
        }
        var saved: String?
        if case .event("click", _, _) = step, let button = Numbers.numbers(in: written).first.flatMap({ list?.control($0) }), button.role == "AXButton" {
            saved = await Reach.shared.ask { FilePanel.nameSaved(by: button.element) }
        }
        let wasChosen: Bool = if case .event("click", _, _) = step, let row = Numbers.numbers(in: written).first.flatMap({ list?.control($0) }), row.role == "AXRow" { await Reach.shared.ask { CalmSettings.isChosen(row) } } else { false }
        let toggle: Control? = if case .event("click", _, _) = step { Numbers.numbers(in: written).first.flatMap { list?.control($0) } } else { nil }
        let state: String? = if let toggle { await ToggleCheck.state(of: toggle) } else { nil }
        let copied = Clipboard.isCopying(step) ? Clipboard.count : nil
        let outcome = await gate.pass(step, act: act, ticket: ticket)
        if case .done = outcome, let copied, !(await Clipboard.changed(since: copied)) { tell(act, "Nothing was copied: the clipboard is as it was.") }
        if case .done = outcome, let toggle, let state, let trouble = await ToggleCheck.trouble(with: toggle, since: state) { tell(act, trouble) }
        if case .done = outcome, wasChosen { tell(act, CalmSettings.chosen) }
        if case .done = outcome, let saved { tell(act, await FilePanel.outcome(of: saved)) }
        report(outcome, act: act, since: start, gate, isWaiting: step == .event("noop", [], []), wasAimed: Numbers.numbers(in: written).isEmpty)
    }

    private static func names(_ app: MacApp, in gate: Gate) -> Bool { Spelling.key(gate.heardWords).contains(Spelling.key(app.name)) }

    /// A place read off the picture is not good enough for the Dock, where one icon is beside the next.
    private func dockIcon(under step: Step, on list: Listing?) -> String? {
        guard case .event(let name, let arguments, _) = step, ["click", "right", "double", "middle", "mousedown", "drag"].contains(name), Numbers.numbers(in: step).isEmpty, !arguments.isEmpty,
              let point = hands.places(name, arguments).first else { return nil }
        return list?.dockIcon(at: point)
    }

    /// The brain takes no turn while a step is at work that may take a while or ask the user.
    func hold(_ act: Int) {
        link.send(["type": "hold", "act": act])
        queue.async { self.checking = true }
        isInWhole = true
    }

    func letGo(_ act: Int) {
        isInWhole = false
        link.send(["type": "resume", "act": act, "let_go": true])
        queue.async { self.checking = false }
    }

    func tell(_ act: Int, _ words: String) {
        Diary.note("   told: \(words.prefix(300))")
        link.send(["type": "told", "act": act, "text": String(words.prefix(11_000))])
    }

    /// No new turn while macOS or Baaz asks the user. What came of it goes to the brain in words.
    private func agenda(_ name: String, _ given: [String], act: Int, saying say: Replies, _ gate: Gate) async {
        let start = Clock.ms()
        link.send(["type": "hold", "act": act])
        queue.async { self.checking = true; self.writing = act }
        defer { queue.async { self.writing = nil } }
        do {
            if name == "remove" {
                let title = try await Agenda.shared.title(of: given.first ?? "")
                let answer = await ask(Question(text: say.mayDelete(title), yes: say.yes, no: say.no))
                guard !Task.isCancelled else { return }
                guard answer == .yes else { queue.async { self.checking = false }; return report(.refused(answer), act: act, since: start, gate) }
            }
            let result = try await AgendaStep.carryOut(name, given)
            guard !Task.isCancelled else { return }
            link.send(["type": "told", "act": act, "text": String(result.prefix(2500))])
            if let app = AgendaStep.app(name, given) { _ = await Opener.open(app) }
            report(.done(Clock.ms()), act: act, since: start, gate)
        } catch {
            guard !Task.isCancelled else { return }
            report(.skipped((error as? Agenda.Trouble)?.words ?? "it did not work"), act: act, since: start, gate)
        }
        link.send(["type": "resume", "act": act, "let_go": false])
        queue.async { self.checking = false }
    }

    private static func missing(_ step: Step, on list: Listing?) -> String {
        if let number = Numbers.numbers(in: step).first(where: { list?.control($0) == nil }) {
            return "#\(number) is not on the screen now; take a number from the newest list. What is not in the list, such as a day in a calendar, needs its place in the screenshot as X,Y without a #, as in click!512,340"
        }
        return "that control is not there any more, or cannot be seen; take it from the newest list, or scroll to it"
    }

    /// Goes into the field, selects what is in it and types over it, each of them through the gate.
    private func fill(_ what: [String], act: Int, on list: Listing?, through gate: Gate, ticket: Int) async {
        let start = Clock.ms()
        guard let number = what.first.flatMap(Numbers.read), let control = list?.control(number), what.count == 2, control.isField && (control.frame.height <= 80 || control.isInPage) || DateWriter.roles.contains(control.role) || control.role == "AXSlider" else {
            report(.skipped("fill takes the number of a text field, a date or a slider, and what goes into it; for a menu button use choose!, for anything else click"), act: act, since: start, gate)
            return
        }
        if control.role == "AXSlider" {
            if control.isInPage, control.away.isEmpty, let spot = await Reach.shared.ask({ SliderWriter.place(what[1], on: control) }), let click = hands.aim("click", at: spot) {
                let outcome = await gate.pass(click, act: act, ticket: ticket)
                guard case .done = outcome, !Task.isCancelled else { return report(outcome, act: act, since: start, gate) }
                try? await Task.sleep(for: .milliseconds(120))
            }
            let problem = await Reach.shared.ask { SliderWriter.write(what[1], into: control.element) }
            return report(problem.map { .skipped($0) } ?? .done(Clock.ms()), act: act, since: start, gate)
        }
        if control.isInPage, DateWriter.roles.contains(control.role) {
            return report(await fillDate(what[1], into: control, act: act, through: gate, ticket: ticket), act: act, since: start, gate)
        }
        if DateWriter.roles.contains(control.role) {
            guard let step = await placed(.event("click", [what[0]], []), on: list) else { return report(.skipped("that field cannot be seen"), act: act, since: start, gate) }
            let outcome = await gate.pass(step, act: act, ticket: ticket)
            guard case .done = outcome, !Task.isCancelled else { return report(outcome, act: act, since: start, gate) }
            let problem = await Reach.shared.ask { DateWriter.write(what[1], into: control) }
            return report(problem.map { .skipped($0) } ?? .done(Clock.ms()), act: act, since: start, gate)
        }
        for step in [.event("click", [what[0]], []), .event("key", ["cmd", "a"], []), .text(what[1])] as [Step] {
            guard let step = await placed(step, on: list) else {
                report(.skipped("that field is not there any more, or cannot be seen"), act: act, since: start, gate)
                return
            }
            let outcome = await gate.pass(step, act: act, ticket: ticket)
            guard case .done = outcome else { report(outcome, act: act, since: start, gate); return }
            // The field gets the keyboard, and may open its suggestions.
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
        }
        report(.done(Clock.ms()), act: act, since: start, gate)
    }

    private static func arguments(_ step: Step) -> [String] { if case .event(_, let all, _) = step { all } else { [] } }

    func report(_ outcome: Gate.Outcome, act: Int, since start: Double, _ gate: Gate, isWaiting: Bool = false, wasAimed: Bool = false) {
        if wasAimed, !gate.hit.isEmpty { Diary.note("   it landed on \(gate.hit)") }
        if !isWaiting { Diary.note("#\(act) \(outcome.name) after \(Int(Clock.ms() - start)) ms") }
        switch outcome {
        case .done(let time):
            if !isWaiting { queue.async { self.begun = max(self.begun, act) } }
            link.send(["type": "did", "act": act, "done": time, "field": gate.isInField, "hit": wasAimed ? gate.hit : ""])
        case .skipped(let why): link.send(["type": "error", "act": act, "error": why])
        case .dropped: break
        case .refused(let answer):
            link.send(["type": "error", "act": act, "error": "the user did not allow it"])
            stop()
            onRefused?(answer)
        }
    }

    /// The step with places for numbers; each control is looked up once more.
    func placed(_ step: Step, on list: Listing?) async -> Step? {
        var places: [Int: [String]] = [:]
        for number in Numbers.numbers(in: step) {
            guard let list, let control = list.control(number), let point = await self.point(of: control, in: list.pid),
                  case .event(_, let there, _)? = hands.aim("move", at: point) else { return nil }
            places[number] = there
            if case .event(let name, _, _) = step, ["click", "double", "triple", "right"].contains(name), let called = list.name(number) {
                DispatchQueue.main.async { Overlay.shared.lead(to: point, saying: Narrator.short(called)) }
            }
        }
        return Numbers.replaced(step) { places[$0] }
    }

    private func point(of control: Control, in pid: pid_t) async -> CGPoint? {
        guard control.isInPage, !control.away.isEmpty else { return await Reach.shared.whereabouts(of: control, in: pid) }
        return await Reach.shared.bringIntoView(control)
    }

    private func lost() {
        if closed { return }
        closed = true
        timer?.cancel()
        timer = nil
        drop()
        onClosed?()
    }
}
