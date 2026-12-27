// Keys, held keys and typed text. A Return inside a text is a Return like any other.

import Foundation

extension Gate {
    private static let own = "the user is writing in Baaz's own bar, which has the keyboard; try again in a moment"

    func keys(_ step: Step, _ name: String, _ names: [String], _ holding: [String], act: Int) async -> Outcome {
        guard !(await senses.isOwnKeyboard()) else { return .skipped(Self.own) }
        let chords = Chord.all(in: names, held: held.union(holding.compactMap(Chord.modifier)))
        // What one key does may change where the next one lands, so only harmless ones may come together.
        if chords.count > 1, chords.contains(where: { GateRules.alone($0) != .pass }) { return .skipped("press one key at a time, with its modifiers") }
        if SystemQuestions.isShowing, SystemQuestions.owns(await senses.focus()) { return .skipped(SystemQuestions.words) }
        var wasAsked = false
        if let chord = chords.first, GateRules.alone(chord) != .pass {
            let place = await senses.focus()
            if chord.key == "return" { await keepOwnWords(in: place) }
            switch await clear(.key(chord), at: place, look: senses.focus) {
            case .blocked(let outcome): return outcome
            case .asked: wasAsked = true
            case .free: break
            }
        }
        if chords.contains(where: { $0.key == "return" }) { written = ""; isShared = false }
        guard name == "keydown" else { return await carry(step) }
        // Held down, these would go on and on, long after the one press that was looked at.
        if let last = chords.last, wasAsked || ["return", "backspace", "delete", "space"].contains(last.key) { return await carry(.event("key", names, holding)) }
        let outcome = await carry(step)
        if case .done = outcome { held.formUnion(names.compactMap(Chord.modifier)); holdsKeys = true }
        return outcome
    }

    func type(_ text: String, act: Int) async -> Outcome {
        guard !(await senses.isOwnKeyboard()) else { return .skipped(Self.own) }
        var last = Outcome.done(Clock.ms())
        for piece in Self.pieces(of: text) {
            last = piece == "\n" ? await pressReturn(act: act) : await write(piece, act: act)
            guard case .done = last else { return last }
        }
        return last
    }

    /// Cut before and after every Return and after every Tab. Other control characters go: some of them
    /// are keys to the app that gets them.
    static func pieces(of text: String) -> [String] {
        var all: [String] = [], run = ""
        func cut() { if !run.isEmpty { all.append(run); run = "" } }
        for letter in text {
            if letter.isNewline || letter == "\u{03}" { cut(); all.append("\n"); continue }
            let kept = String(String.UnicodeScalarView(letter.unicodeScalars.filter { $0 == "\t" || $0.properties.generalCategory != .control }))
            run += kept
            if kept == "\t" { cut() }
        }
        cut()
        return all
    }

    private func write(_ text: String, act: Int) async -> Outcome {
        if typing != act {
            // With a modifier held, letters are shortcuts, one by one.
            if !held.isDisjoint(with: ["cmd", "ctrl", "alt"]) { return .skipped("let go of the held keys before typing") }
            let place = await senses.focus()
            if case .blocked(let outcome) = await clear(.write, at: place, look: senses.focus) { return outcome }
            typing = act
        }
        let outcome = await carry(.text(text))
        written += text
        if text.hasSuffix("\t") {
            typing = nil  // the next field is another place
            await senses.pause(120)
        }
        return outcome
    }

    /// Return should open what was typed, not what the browser made of it.
    private func keepOwnWords(in place: Place) async {
        guard !written.isEmpty, !isShared, await senses.hasAddition(place) else { return }
        Diary.note("   the browser had finished the address; its part is taken away")
        _ = await carry(.event("key", ["delete"], []))
        await senses.pause(40)
    }

    /// One yes covers the Returns of one text, as long as they go to the same place.
    private func pressReturn(act: Int) async -> Outcome {
        let place = await senses.focus()
        if let yes = sending, yes.act == act, yes.place.isSame(as: place) { return await carry(.text("\n")) }
        switch await clear(.key(Chord("return", held: held)), at: place, sendsLines: true, look: senses.focus) {
        case .blocked(let outcome): return outcome
        case .asked: sending = (act, place)
        case .free: break
        }
        await keepOwnWords(in: place)
        written = ""
        isShared = false
        // In one line of a form Return may have gone on to another place.
        if !place.spot.hasManyLines { typing = nil }
        return await carry(.text("\n"))
    }
}
