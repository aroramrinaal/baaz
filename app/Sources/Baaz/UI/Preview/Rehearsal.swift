// `Baaz preview`: the real interface with a made-up task. No capture, no clicks, no brain.
// --state orb|menu|field|working|asking|done|failed|trouble|welcome|tour holds one, and so do the voice states in
// RehearsedVoice; without it the whole task plays. --picture FILE saves Baaz's own window and quits, --after SECONDS
// says when. The tour starts on --page N, and --beat N holds its scene on one moment.

import AppKit

@MainActor enum Rehearsal {
    private static var model: Model { Panel.model }
    private static let request = "Safari kholo aur Delhi ka mausam batao"
    private static let program = ["«key!cmd,space»", "«type!\"Safari\"»", "«key!return»", "«click!480,60»", "«type!\"Delhi weather\"»", "«key!return»"]

    static func run() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Panel.open()
        MenuBar.shared.install(model)
        EditMenu.install()
        if let file = Arguments.value("picture") { Portrait.take(to: file) }
        Task { if let state = Arguments.value("state") { hold(state) } else { await play() } }
        app.run()
    }

    private static func hold(_ state: String) {
        switch state {
        case "orb": break
        case "menu": DispatchQueue.main.asyncAfter(deadline: .now() + 1) { FalconMenu.shared.open() }
        case "field": Panel.summon()
        case "working": begin(moves: 4)
        case "asking": begin(moves: 1); Task { _ = await model.asking.ask(Question(text: "Mail mein “Send” dabaa doon?", yes: "Haan", no: "Nahi")) }
        case "done": begin(moves: 6); finish(.done, "दिल्ली में अभी 14°C है, हल्का कोहरा है। कल सुबह घना कोहरा रह सकता है।")
        case "failed": begin(moves: 3); finish(.failed, "Safari did not open. Is it still installed?")
        case "trouble": model.trouble = .permission(.control)
        case "welcome": WelcomeWindow.show()
        case "tour": WelcomeWindow.show(touring: true)
        default:
            guard !RehearsedVoice.hold(state, model) else { return }
            fail("--state orb | menu | field | working | asking | done | failed | trouble | welcome | tour | " + RehearsedVoice.states.joined(separator: " | "))
        }
    }

    private static func begin(moves: Int) {
        model.run = Run(request, at: .now.addingTimeInterval(-Double(moves)))
        model.timing = "412 ms"
        model.state = .working
        for number in 0..<moves { act(number) }
    }

    private static func act(_ number: Int) {
        if let move = Narrator.move(program[number], number: number, in: number < 3 ? "Finder" : "Safari") { model.run?.add(move) }
    }

    private static func finish(_ outcome: Run.Outcome, _ reply: String) {
        model.state = .ready
        model.run?.end(outcome, reply)
    }

    private static func play() async {
        func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
        while true {
            await wait(1.5)
            Panel.summon()
            await wait(1)
            for letter in request { model.typed.append(letter); await wait(0.04) }
            await wait(0.5)
            model.typed = ""
            Panel.giveBackKeys()
            begin(moves: 0)
            for number in program.indices where model.run?.isLive == true { await wait(1.1); act(number) }
            await wait(1.2)
            if model.run?.isLive == true { finish(.done, "दिल्ली में अभी 14°C है, हल्का कोहरा है।") }
            await wait(6)
            Panel.fold()
        }
    }
}
