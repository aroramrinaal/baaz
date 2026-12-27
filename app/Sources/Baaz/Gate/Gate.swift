// Stands between the model and the hands: every step of the live loop comes through here, one at a time.
// First the fixed rules, then the brain's check, then the user, who has the last word. A yes is for one
// action on the thing that was asked about, and that is looked at again before anything is pressed.

import CoreGraphics
import Foundation

final class Gate: @unchecked Sendable {
    enum Outcome: Equatable {
        case done(Double)
        /// Not carried out, and why, for the model; it may try something else.
        case skipped(String)
        /// The user said no, or nothing. The task ends.
        case refused(Question.Answer)
        /// The task was stopped, or the step was of no use any more.
        case dropped

        var name: String {
            switch self {
            case .done: "done"
            case .skipped(let why): "NOT done (\(why))"
            case .refused: "refused"
            case .dropped: "dropped"
            }
        }
    }

    enum Way { case free, asked, blocked(Outcome) }

    let senses: GateSenses
    private let lock = NSLock()
    private var request = "", heard = 0.0, order = Order(), tongue = Tongue.english
    var say: Replies { lock.lock(); defer { lock.unlock() }; return Replies(tongue: tongue) }

    // Only the line's one job at a time touches these.
    var held: Set<String> = [], holdsKeys = false
    var pressed: (point: CGPoint, place: Place)?
    /// The typing that needs no second look, and the one whose Returns were approved.
    /// What was typed since the last Return or click; only looked at here, never sent or logged.
    var written = ""
    var typing: Int?, sending: (act: Int, place: Place)?
    /// Whether the last step was a click into a text field, which hardly shows in a screenshot.
    private(set) var isInField = false
    /// What the last press landed on, in words for the model.
    private(set) var hit = ""
    private var spoilt: Int?, ticket = 0
    /// The user has been typing too, so what stands in the line is not only what was written here.
    var isShared = false
    private(set) var hasAsked = false
    /// The names that an order of the user has already been used for.
    private var used: Set<String> = []
    private var menuYes: (deed: Deed, place: Place, until: Double)?

    init(senses: GateSenses) { self.senses = senses }

    /// What the user wants, for the check, for what needs no question, and for the language of the questions.
    /// The check also gets what was asked shortly before: "figure it out yourself" says little alone.
    func hear(_ text: String, alsoBefore: Bool, inTerminal: Bool = false) {
        lock.lock(); defer { lock.unlock() }
        let isRecent = Clock.ms() - heard < 90_000 && !request.isEmpty
        order = Order(alsoBefore && !request.isEmpty ? request + ", " + text : text, inTerminal: inTerminal)
        request = alsoBefore && !request.isEmpty || isRecent ? String(request.suffix(500)) + "; " + text : text
        heard = Clock.ms()
        used = []
        tongue = Tongue.guess(text)
    }

    /// The user said to close or quit something.
    var hasOrderToClose: Bool { ordered.closes }
    var mayUseTerminal: Bool { ordered.commands || ordered.works }
    var heardWords: String { wanted }
    private var wanted: String { lock.lock(); defer { lock.unlock() }; return request }
    private var ordered: Order { lock.lock(); defer { lock.unlock() }; return order }

    func pass(_ step: Step, act: Int, ticket: Int) async -> Outcome {
        // What comes after a step that was not carried out is not carried out either.
        guard spoilt != act else { return .dropped }
        begin(ticket)
        let looks = looksFirst(step, act: act)
        if looks { senses.hold(act) }
        let outcome = await handle(step, act: act)
        if Task.isCancelled { return .dropped }
        if case .refused = outcome { return outcome }  // the task ends, so the brain must not go on
        if case .skipped = outcome { spoilt = act }
        if looks { senses.resume(act, hasAsked) }
        return outcome
    }

    /// The same action may go on another way after a step of it that did not work.
    func forgive() { spoilt = nil }

    func begin(_ ticket: Int) {
        self.ticket = ticket
        hasAsked = false
        isInField = false
        hit = ""
    }

    private func looksFirst(_ step: Step, act: Int) -> Bool {
        switch step {
        // Letters go on where the first one was looked at; a Return or a Tab among them is looked at anew.
        case .text(let text): typing != act || Self.pieces(of: text) != [text] || text.hasSuffix("\t") || text == "\n"
        case .event(let name, _, _): ["click", "double", "triple", "middle", "mousedown", "mouseup", "drag", "key", "keydown"].contains(name)
        case .bad: false
        }
    }

    private func handle(_ step: Step, act: Int) async -> Outcome {
        guard case .event(let name, let arguments, let holding) = step else {
            if case .text(let text) = step { return await type(text, act: act) }
            return .skipped("that is not an event")
        }
        if act != typing { typing = nil }
        switch name {
        case "click", "double", "triple", "middle", "mousedown": return await press(step, name, arguments)
        case "mouseup": return await release(step, arguments)
        case "drag": return await drag(step, arguments)
        case "key", "keydown": return await keys(step, name, arguments, holding, act: act)
        case "keyup":
            held = arguments.isEmpty ? [] : held.subtracting(arguments.compactMap(Chord.modifier))
            return await carry(step)
        case "done", "fail":
            // The hands let go of everything, which must not drop something in passing.
            await letGo()
            return await carry(step)
        // A right click opens a menu; what is in it comes through here again.
        case "right":
            if let point = senses.points(name, arguments).first { hit = await senses.at(point).words }
            return await carry(step)
        // The rest changes nothing.
        case "move", "scroll", "noop", "pause", "answer", "point", "note", "mark", "arrow", "clear", "type": return await carry(step)
        default: return .skipped("there is no event \(name)")
        }
    }

    func carry(_ step: Step) async -> Outcome {
        guard !Task.isCancelled, let time = await senses.carry(step, ticket) else { return .dropped }
        return .done(time)
    }

    /// Whether a deed may be done at a place. `look` reads the place again after a yes.
    func clear(_ deed: Deed, at place: Place, point: CGPoint? = nil, sendsLines: Bool = false, look: () async -> Place) async -> Way {
        if SystemQuestions.owns(place) {
            Diary.note("   gate never: a question of macOS")
            return .blocked(.skipped(SystemQuestions.words))
        }
        if !wanted.isEmpty, FinderHabits.isUncalledFor(deed, at: place, request: wanted) {
            Diary.note("   gate never: nobody asked to delete")
            return .blocked(.skipped(FinderHabits.uncalled))
        }
        if BookmarkHabits.isUncalledFor(deed, at: place, ordered.naming) {
            Diary.note("   gate never: a bookmark nobody spoke of")
            return .blocked(.skipped(BookmarkHabits.uncalled))
        }
        if FinderHabits.isOrderedAway(deed, at: place, ordered.naming) {
            Diary.note("   gate pass: the user said to delete it, and the bin keeps it")
            return .free
        }
        let verdict = DockHabits.isFree(deed, at: place, request: wanted) || FinderHabits.isNamed(deed, at: place, request: wanted) ? .pass : GateRules.judge(deed, at: place)
        Diary.note("   gate \(verdict): \(place.appName) \(place.spot.sort) \(place.spot.role) “\(Secrets.masked(place.spot.label))” \(place.sites.first ?? "")")
        if verdict != .pass, !(isShared && deed.isReturn), !GateRules.isGrave(deed, at: place), ordered.covers(deed, at: place, typed: written) {
            Diary.note("   the user asked for it")
            return .free
        }
        // One order is for one press, so "click Delete" does not empty a whole list.
        if verdict != .pass, ordered.names(deed, at: place), !used.contains(place.spot.label) {
            used.insert(place.spot.label)
            Diary.note("   the user named it")
            return .free
        }
        switch verdict {
        case .pass: return .free
        case .unclear:
            let risky = await senses.isRisky(deed, place, wanted)
            Diary.note("   prism says ask: \(risky.map(String.init) ?? "no answer")")
            guard !Task.isCancelled else { return .blocked(.dropped) }
            if risky == false { return .free }
        case .ask: break
        }
        if wasApproved(deed, place) { return .asked }

        let keys = held
        hasAsked = true
        await letGo()  // or they would get in the way of the user's own keys and clicks
        let answer = await senses.ask(Question(text: say.mayGo(deed, at: place, sendsLines: sendsLines), yes: say.yes, no: say.no), point)
        guard !Task.isCancelled else { return .blocked(.dropped) }
        Diary.note("   user answered \(answer)")
        guard answer == .yes else { return .blocked(.refused(answer)) }

        await senses.pause(150)  // the app in front gets the keyboard back
        let now = await look()
        guard !Task.isCancelled else { return .blocked(.dropped) }
        guard now.isSame(as: place) else {
            // Clicking on yes closes an open menu. The same item may be chosen once more without asking.
            if place.spot.isMenuItem { menuYes = (deed, place, Clock.ms() + 30_000) }
            return .blocked(.skipped("the user agreed, but what was there has changed; look at the screen again"))
        }
        if !keys.isEmpty {
            guard case .done = await carry(.event("keydown", keys.sorted(), [])) else { return .blocked(.dropped) }
            held = keys
            holdsKeys = true
        }
        return .asked
    }

    private func wasApproved(_ deed: Deed, _ place: Place) -> Bool {
        guard let yes = menuYes else { return false }
        guard Clock.ms() < yes.until else { menuYes = nil; return false }
        let old = yes.place
        guard yes.deed == deed, place.spot.isMenuItem, old.pid == place.pid, old.window == place.window, old.sites == place.sites, old.dialog == place.dialog, old.about == place.about, old.spot.label == place.spot.label else { return false }
        menuYes = nil
        return true
    }

    /// The hands have let go of everything, and nothing is as it was left.
    func wasTakenOver() {
        held = []
        holdsKeys = false
        pressed = nil
        typing = nil
        sending = nil
        menuYes = nil
        isShared = true
    }

    func landed(in place: Place) {
        isInField = place.spot.isField
        hit = place.words
    }

    func letGo() async {
        guard holdsKeys || pressed != nil else { return }
        held = []
        holdsKeys = false
        pressed = nil
        await senses.letGo(ticket)
    }
}
