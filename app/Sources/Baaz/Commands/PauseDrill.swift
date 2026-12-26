// Stories for holding still when the user takes over, played on a model without a brain, a screen or hands.

import CoreGraphics
import Foundation

@MainActor enum PauseDrill {
    static func play(_ expect: (String, Bool) -> Void) async {
        func working(local: Bool = false) -> VoiceStage {
            let s = VoiceStage()
            s.model.run = Run("Priya ko mail likho")
            if local { s.model.local = Task { try? await Task.sleep(for: .seconds(5)) } } else { s.model.state = .working }
            return s
        }
        let away = CGPoint(x: -5000, y: -5000)

        let idle = VoiceStage()
        idle.model.userDid(.key, at: away)
        expect("nothing to hold while nothing goes on", !idle.model.brakes.isOn)

        let s = working()
        s.model.userDid(.pointer, at: away)
        expect("moving the pointer holds it at once", s.model.brakes.isOn && s.model.pauseText == "Paused while you use the Mac")
        await s.wait(0.5)
        s.model.userDid(.pointer, at: away)
        await s.wait(0.5)
        expect("and as long as it moves", s.model.brakes.isOn)
        await s.wait(0.5)
        expect("then it goes on by itself", !s.model.brakes.isOn && s.model.busy)

        let clicked = working()
        clicked.model.userDid(.click, at: away)
        clicked.model.userDid(.pointer, at: away)
        await clicked.wait(1.2)
        expect("a click is given longer, also with a move after it", clicked.model.brakes.isOn)
        await clicked.wait(1.1)
        expect("but not for ever", !clicked.model.brakes.isOn)

        let typed = working()
        typed.model.userDid(.key, at: away)
        typed.model.userDid(.click, at: away)
        await typed.wait(2.3)
        expect("after typing it waits to be told", typed.model.brakes.waitsForUser && typed.model.pauseText == "Paused while you type")
        await typed.say("Carry on.")
        expect("“carry on” lets it go on, and is no request", !typed.model.brakes.isOn && typed.asked.isEmpty && typed.model.busy)

        let talked = working()
        talked.voice.press()
        expect("the talk key holds it before a word is known", talked.model.brakes.isOn)
        await talked.wait(0.08)
        talked.voice.release()
        await talked.wait()
        expect("nothing said: it goes on", !talked.model.brakes.isOn && talked.model.busy)
        await talked.say("Ek minute.")
        expect("“ek minute” holds it", talked.model.brakes.waitsForUser && talked.asked.isEmpty && talked.model.busy)
        await talked.say("Aage badho.")
        expect("“aage badho” ends that", !talked.model.brakes.isOn)
        await talked.say("Nahi, Rahul ko likho.")
        expect("anything else is a request", talked.asked == ["Nahi, Rahul ko likho"])
        await talked.say("Ruko.")
        expect("and “ruko” still stops it for good", talked.model.run?.outcome == .stopped && !talked.model.brakes.isOn)

        let asked = working()
        let question = Task { await asked.model.asking.ask(Question(text: "Send?", yes: "Haan", no: "Nahi")) }
        await asked.wait()
        asked.model.userDid(.click, at: away)
        expect("an open question is not held up", !asked.model.brakes.isOn && asked.model.question != nil)
        asked.model.answer(.no)
        _ = await question.value

        let rule = working(local: true)
        rule.model.userDid(.pointer, at: away)
        expect("a rule does not mind the pointer", !rule.model.brakes.isOn)
        rule.model.userDid(.key, at: away)
        expect("but it does mind typing", rule.model.brakes.isOn)
        let began = Clock.ms()
        Task { try? await Task.sleep(for: .milliseconds(200)); rule.model.carryOn() }
        let waited = await rule.model.waitWhileHeld()
        expect("and waits until it may go on", waited && Clock.ms() - began > 150)
        rule.model.stop()

        let ended = working()
        ended.model.userDid(.key, at: away)
        ended.model.run?.end(.done)
        expect("a task that ends holds nothing any more", !ended.model.brakes.isOn)

        let written = working()
        written.model.composing = true
        expect("writing in the bar holds it", written.model.brakes.isOn)
        written.model.composing = false
        await written.wait()
        expect("folding the bar lets it go on", !written.model.brakes.isOn)

        for words in ["ruko", "stop", "pause the music", "wait for the download"] { expect("“\(words)” is no short wait", !PauseWords.isWait(words)) }
    }
}
