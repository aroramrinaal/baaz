// Hold to talk, from the key going down until the words are handed over. A short press is a tap, and of a
// tap nothing leaves the Mac. The words go to whoever asked for them; what they mean is not decided here.
// Each hold has a number, so that whatever an older one still says is thrown away.

import Foundation

@MainActor final class Voice: ObservableObject {
    enum Phase: Equatable {
        case idle
        /// The key is down and the microphone is not giving any sound yet.
        case opening
        case listening
        /// There is a voice.
        case hearing
        /// The key is up and the last words are on their way.
        case finishing
        case note(VoiceNote)

        var isHeld: Bool { self == .opening || self == .listening || self == .hearing }
    }

    /// Seconds. The drill has shorter ones.
    struct Patience {
        var tap = 0.25, firstSound = 2.5, words = 8.0, longest = 60.0, note = 2.6
    }

    /// One hold's words, and the question that was open when it began.
    struct Said: Equatable { let text: String, question: UUID?, tooLong: Bool }

    @Published private(set) var phase = Phase.idle { didSet { if phase != oldValue { onPhase?(phase) } } }
    @Published private(set) var words = "" { didSet { if !words.isEmpty, words != oldValue { onWords?(words) } } }
    let meter = VoiceMeter()

    var onPhase: ((Phase) -> Void)?
    /// All the words so far, while the key is down; they may still change.
    var onWords: ((String) -> Void)?
    var onTap: (() -> Void)?
    var onSaid: ((Said) -> Void)?
    var onTrouble: ((Trouble) -> Void)?
    var openQuestion: () -> UUID? = { nil }
    var isAllowed: () -> Bool = { Permission.microphone.isGranted }

    private let source: SoundSource, makeEar: () -> Hearing, patience: Patience
    private enum Key { case up, down, spent }
    private var key = Key.up
    private var ear: Hearing?
    private var loudness = Loudness()
    private var turn = 0
    private var began = 0.0, letGo = 0.0
    private var question: UUID?
    private var early: Trouble?
    private var isLong = false

    init(source: SoundSource = Microphone(), ear: @escaping () -> Hearing = { Ear() }, patience: Patience = Patience()) {
        self.source = source
        makeEar = ear
        self.patience = patience
    }

    func press() {
        guard key == .up else { return }
        drop()
        key = .down
        began = Clock.ms()
        question = openQuestion()
        if isAllowed() { listen() } else { early = .permission(.microphone) }
        after(patience.tap) { $0.isNoTap() }
        after(patience.longest) { $0.wasLong() }
    }

    func release() {
        let was = key
        key = .up
        guard was == .down else { return }
        source.stop()
        if Clock.ms() - began < patience.tap * 1000 {
            drop()
            onTap?()
        } else { finish() }
    }

    /// Forget this hold and do nothing: Esc, or the bar was folded away.
    func cancel() {
        if key == .down { key = .spent }
        drop()
    }

    /// Say something small in the bar for a moment.
    func say(_ note: VoiceNote) {
        drop()
        phase = .note(note)
        after(patience.note) { $0.phase = .idle }
    }

    // MARK: - One hold

    private func listen() {
        let mine = turn, ear = makeEar(), loudness = Loudness()
        self.ear = ear
        self.loudness = loudness
        phase = .opening
        ear.onEvent = { [weak self] event in Self.onMain { self?.heard(event, in: mine) } }
        source.start({ [weak self] pcm in
            ear.hear(pcm)
            loudness.take(pcm)
            Self.onMain { self?.felt(in: mine) }
        }, trouble: { [weak self] what in Self.onMain { self?.failed(.voice(what), in: mine) } })
        after(patience.firstSound) { if $0.phase == .opening { $0.failed(.voice(.silentMicrophone), in: mine) } }
    }

    /// Held long enough to be meant. Only now does any sound go out.
    private func isNoTap() {
        guard key == .down else { return }
        if let early { fail(early) } else { ear?.open() }
    }

    private func felt(in mine: Int) {
        guard mine == turn, phase.isHeld else { return }
        if phase == .opening {
            Diary.note("voice: microphone after \(Int(Clock.ms() - began)) ms")
            phase = .listening
        }
        if phase == .listening, loudness.heardVoice { phase = .hearing }
        meter.show(loudness.level)
    }

    private func finish() {
        guard let ear else { return }
        letGo = Clock.ms()
        guard loudness.heardVoice else {
            Diary.note("voice: nothing heard in \(Int(letGo - began)) ms")
            return say(.nothingHeard)
        }
        phase = .finishing
        meter.show(0)
        ear.release()
        after(patience.words) { $0.fail(.voice(.slow)) }
    }

    /// Someone may be leaning on the key. The words are kept, but the user has to send them.
    private func wasLong() {
        guard key == .down, phase.isHeld else { return }
        key = .spent
        isLong = true
        source.stop()
        finish()
    }

    private func heard(_ event: HearingEvent, in mine: Int) {
        guard mine == turn else { return }
        switch event {
        case .words(let text): if loudness.heardVoice { words = text }
        case .trouble(let what): fail(.voice(what))
        case .final(let text):
            let said = Said(text: Self.tidy(text), question: question, tooLong: isLong)
            Diary.note("voice: \(said.text.isEmpty ? "no words" : "words") \(Int(Clock.ms() - letGo)) ms after letting go, held \(Int(letGo - began)) ms")
            if said.text.isEmpty { say(.nothingHeard) } else {
                drop()
                onSaid?(said)
            }
        }
    }

    /// Before the press has shown not to be a tap, trouble waits: a tap has no need of a microphone.
    private func failed(_ why: Trouble, in mine: Int) {
        guard mine == turn else { return }
        if key == .down, Clock.ms() - began < patience.tap * 1000 { early = why } else { fail(why) }
    }

    private func fail(_ why: Trouble) {
        Diary.note("voice: \(why)")
        cancel()
        onTrouble?(why)
    }

    private func drop() {
        turn += 1
        source.stop()
        ear?.close()
        ear = nil
        early = nil
        isLong = false
        words = ""
        meter.show(0)
        phase = .idle
    }

    private func after(_ seconds: Double, _ act: @escaping @MainActor (Voice) -> Void) {
        let mine = turn
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            MainActor.assumeIsolated { if let self, self.turn == mine { act(self) } }
        }
    }

    nonisolated private static func onMain(_ act: @escaping @MainActor () -> Void) {
        DispatchQueue.main.async { MainActor.assumeIsolated { act() } }
    }

    /// Speech recognition ends a sentence with a full stop, which nobody types and which "type hello" would type.
    static func tidy(_ text: String) -> String {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let last = text.last, last == "." || last == "।", !text.hasSuffix("..") else { return text }
        return String(text.dropLast()).trimmingCharacters(in: .whitespaces)
    }

    // MARK: - For the preview

    /// Holds one state still, with no microphone.
    func pose(_ phase: Phase, words: String = "", level: Double = 0) {
        self.phase = phase
        self.words = words
        meter.show(level)
    }
}
