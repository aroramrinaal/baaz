// Carries out what the rules understood, step after step, without the model and without capture.
// It stops at the first step that fails; when a step is unclear, the rest of the request is handed over.

import AppKit

@MainActor final class LocalRun {
    let hands: Hands
    let say: Replies
    let ask: (Question) async -> Question.Answer
    let request: String
    private let reading: Reading
    private let show: (Move) -> Void
    /// Waits for as long as the user has the Mac, and says whether it had to.
    let held: () async -> Bool
    private var moves = 0
    /// What was begun while the user was talking.
    private let begun: Task<[Command], Never>?

    init(_ reading: Reading, after begun: Task<[Command], Never>? = nil, hands: Hands, ask: @escaping (Question) async -> Question.Answer, show: @escaping (Move) -> Void, held: @escaping () async -> Bool = { false }) {
        self.reading = reading
        self.begun = begun
        self.hands = hands
        self.ask = ask
        self.show = show
        self.held = held
        say = Replies(tongue: reading.tongue)
        request = reading.request
    }

    func carryOut() async -> LocalEnd {
        // The bar has just let go of the keyboard; the app in front needs a moment to have it.
        await pause(80)
        var replies: [String] = []
        let done = await begun?.value ?? [], isBegun = zip(reading.parts, done).allSatisfy { $0.command == $1 }
        for (place, part) in reading.parts.enumerated() {
            if isBegun, place < done.count { replies.append(alreadyDone(part.command)); continue }
            // What the user did meanwhile may have changed what the words are about, so the model looks.
            if await held() { return .handOver(reading.rest(from: place)) }
            let end = await carryOut(part.command, last: place == reading.parts.count - 1)
            guard !Task.isCancelled else { return .declined("") }
            switch end {
            case .done(let reply):
                replies.append(reply)
                Lately.shared.did(part.command)
            case .failed(let reply): return .failed((replies + [reply]).joined(separator: " "))
            case .declined(let reply): return .declined((replies + [reply]).joined(separator: " "))
            case .unsure: return .handOver(reading.rest(from: place))
            }
        }
        return .done(replies.joined(separator: " "))
    }

    func carryOut(_ command: Command, last: Bool) async -> StepEnd {
        switch command {
        case .open(let app): await open(app, ready: !last)
        case .quit(let app): await quit(app)
        case .scroll(let scroll): await self.scroll(scroll)
        case .shortcut(let shortcut): await press(shortcut)
        case .closeWindow: await closeWindow()
        case .tab(let name, let close): await tab(name, close: close)
        case .findText(let text): await find(text)
        case .key(let keys): await press(keys: keys)
        case .type(let text): await type(text)
        case .visit(let url, let browser): await visit(url, in: browser)
        case .press(let target): await press(target)
        case .sound(let sound): await change(sound)
        case .brightness(let up, let amount): await brightness(up: up, amount)
        case .media(let media): await play(media)
        case .screenshot: await screenshot()
        case .fullScreen(let on): await fullScreen(on)
        case .again: await onceMore(onlyScrolling: false)
        case .keepScrolling: await onceMore(onlyScrolling: true)
        case .stop, .search: .unsure
        }
    }

    private func alreadyDone(_ command: Command) -> String {
        switch command {
        case .open(let app): say.opened(app.name)
        case .visit(let url, _): say.opened(url.host() ?? url.absoluteString)
        default: say.done
        }
    }

    /// The app that gets the keys: never Baaz itself.
    var front: NSRunningApplication? {
        NSWorkspace.shared.frontmostApplication.flatMap { $0.processIdentifier == getpid() ? nil : $0 }
    }

    /// Local moves count down from -1, so they never meet the numbers of the model's actions.
    func note(_ symbol: String, _ label: String, in place: String = "") {
        guard !Task.isCancelled else { return }
        moves += 1
        show(Move(id: -moves, symbol: symbol, label: label, place: place))
    }

    func confirm(_ text: String) async -> StepEnd? {
        switch await ask(Question(text: text, yes: say.yes, no: say.no)) {
        case .yes: nil
        case .no: .declined(say.left)
        case .none: .declined(say.noAnswer)
        }
    }

    func pause(_ milliseconds: Int) async { try? await Task.sleep(for: .milliseconds(milliseconds)) }

    /// Looks again a few times, for a little over a second, until something is different.
    func evidence(since before: Trace?, in pid: pid_t, on hit: AXUIElement? = nil, target: Control? = nil) async -> Evidence {
        guard let before else { return .unknown }
        var read = false
        for wait in [80, 150, 250, 350, 450] {
            await pause(wait)
            guard !Task.isCancelled else { return .unknown }
            guard let now = await Reach.shared.trace(pid, on: hit, target: target) else { continue }
            if now != before { return .changed }
            read = true
        }
        return read ? .same : .unknown
    }
}
