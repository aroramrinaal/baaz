// `Baaz voice --drill` plays the stories in VoiceDrill. `Baaz voice FILE.pcm …` holds the key for as long as
// each recording (16 kHz mono 16-bit) lasts and sends it through the real voice code, brain and Sarvam; it
// prints what would begin while talking, the request that comes out and how the rules read it, and does none of it.
// --words prints them as they come; --cut SECONDS lets go of the key early; --asking has a question open, for a yes or a no. No microphone is opened in either.
// `Baaz voice --times` does open it, to measure how fast it is; see MicrophoneTimes.

import AppKit
import Combine

@MainActor enum VoiceCommand {
    static func run() {
        let files = Arguments.all.dropFirst().filter { $0.hasSuffix(".pcm") }
        if Arguments.has("times") {
            Task { await MicrophoneTimes.run(); exit(0) }
            return NSApplication.shared.run()
        }
        guard Arguments.has("drill") || !files.isEmpty else { fail("Baaz voice --drill | Baaz voice FILE.pcm …") }
        Task {
            var wrong = 0
            if Arguments.has("drill") { wrong = await VoiceDrill.play() } else {
                for file in files { await play(file) }
                Brain.shared.stop()
            }
            exit(wrong > 0 ? 1 : 0)
        }
        NSApplication.shared.run()
    }

    private static func play(_ file: String) async {
        guard let pcm = FileManager.default.contents(atPath: file) else { fail("Cannot read \(file)") }
        let sound = RecordedSound(pcm), voice = Voice(source: sound), model = Model(voice: voice)
        let once = Once<String>()
        voice.isAllowed = { true }
        model.instead = { once.give("asked “\($0)”  → " + RulesCommand.words(RuleReader(apps: SampleApps.index).read($0))) }
        var first: Double?, letGo = 0.0
        AppShelf.shared.refresh()  // what is begun early needs the names of the apps
        try? await Task.sleep(for: .seconds(1))
        let start = Clock.ms()
        model.insteadEarly = { print("    \(Int(Clock.ms() - start)) ms, still talking: \($0)") }
        let words = voice.$words.sink { if !$0.isEmpty, first == nil { first = Clock.ms() - start }
            if Arguments.has("words"), !$0.isEmpty { print("    \(Int(Clock.ms() - start)) ms “\($0)”") } }
        let phases = voice.$phase.sink { phase in
            if case .note(let note) = phase { once.give("note: \(note.text)") }
            // By then a request would have come out.
            if phase == .idle, letGo > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { once.give("a stop: nothing asked") } }
        }
        let troubles = model.$trouble.sink { if let trouble = $0 { once.give("trouble: \(trouble.text)") } }
        voice.onTap = { once.give("a tap") }
        defer { words.cancel(); phases.cancel(); troubles.cancel() }

        if Arguments.has("asking") {
            Task { once.give("answered \(await model.asking.ask(Question(text: "Send?", yes: "Haan", no: "Nahi")))") }
            try? await Task.sleep(for: .seconds(0.05))
        }

        voice.press()
        try? await Task.sleep(for: .seconds(max(0.01, sound.seconds - Arguments.number("cut", 0))))
        letGo = Clock.ms()
        voice.release()
        let end = await once.wait(atMost: 12, otherwise: "no end")
        let after = Int(Clock.ms() - letGo)
        print("\((file as NSString).lastPathComponent)  held \(Int(letGo - start)) ms, first words \(first.map { "\(Int($0)) ms" } ?? "-"), done \(after) ms after letting go\n    \(end)")
    }
}
