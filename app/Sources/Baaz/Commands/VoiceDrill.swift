// Stories for hold-to-talk, played with a made-up microphone and ear, each with how it should end.

import AVFoundation
import Foundation

@MainActor enum VoiceDrill {
    private static var right = 0, wrong = 0

    private static func expect(_ story: String, _ isRight: Bool, _ got: @autoclosure () -> String = "") {
        if isRight { right += 1; if Arguments.has("all") { print("ok     \(story)") } } else { wrong += 1; print("WRONG  \(story)  \(got())") }
    }

    /// Returns how many went wrong. The stories do not depend on each other, so they are played side by side.
    static func play() async -> Int {
        await withTaskGroup(of: Void.self) { all in
            for story in [plain, taps, silence, slips, longHold, troubles, denied, replaced, answers, lateAnswers, stops, drafts, headstarts] { all.addTask { await story() } }
        }
        pieces()
        whileTalking()
        print("\(right) right, \(wrong) wrong")
        return wrong
    }

    private static func plain() async {
        let s = VoiceStage()
        s.voice.press()
        expect("the bar answers the key at once", s.model.voicePhase == .opening && s.model.expanded)
        expect("nothing goes out before the press is meant", !s.ear.isOpen)
        s.microphone.sound(loud: false)
        await s.wait()
        expect("sound without a voice is listening", s.model.voicePhase == .listening)
        s.microphone.sound()
        await s.wait(0.08)
        expect("a voice is hearing", s.model.voicePhase == .hearing && s.voice.meter.level > 0.5, "\(s.model.voicePhase) \(s.voice.meter.level)")
        expect("what was said while opening is not lost", s.ear.isOpen && s.ear.heard == 20 * 640, "\(s.ear.heard)")
        await s.hear(.words("Safari kholo"))
        expect("words show as they come", s.voice.words == "Safari kholo" && s.asked.isEmpty)
        expect("the bar does not ask for the keyboard", !s.model.composing)
        s.voice.release()
        expect("letting go turns the microphone off", !s.microphone.isOn && s.ear.isReleased && s.model.voicePhase == .finishing)
        await s.hear(.final("Safari kholo."))
        expect("the final words are asked as if typed", s.asked == ["Safari kholo"], "\(s.asked)")
        expect("and the bar is itself again", s.model.voicePhase == .idle && s.voice.words.isEmpty && s.ear.isClosed)
        s.ears[0].onEvent?(.final("Safari kholo."))
        await s.wait()
        expect("a second final is not a second request", s.asked.count == 1)
    }

    private static func taps() async {
        let s = VoiceStage()
        s.voice.press()
        s.microphone.sound()
        s.voice.release()
        await s.wait(0.08)
        expect("a short press is a tap", s.taps == 1 && s.model.voicePhase == .idle)
        expect("a tap sends nothing", s.ears.count == 1 && !s.ear.isOpen && s.ear.isClosed && !s.microphone.isOn)
        s.voice.release()
        expect("a second release does nothing", s.taps == 1)
        s.voice.press(); s.voice.press()
        expect("a key that repeats is one press", s.microphone.starts == 2)
        s.voice.release()
    }

    private static func silence() async {
        let s = VoiceStage()
        await s.hold(loud: false)
        await s.hear(.words("Okay"))
        expect("made-up words in silence are not shown", s.voice.words.isEmpty)
        s.voice.release()
        await s.wait()
        expect("silence is said gently", s.model.voicePhase == .note(.nothingHeard) && s.asked.isEmpty)
        await s.hear(.final("Okay."))
        expect("and is never a request", s.asked.isEmpty)
        await s.wait(0.15)
        expect("the note goes away by itself", s.model.voicePhase == .idle)
        await s.say("  ")
        expect("a noise without words is nothing heard", s.model.voicePhase == .note(.nothingHeard) && s.asked.isEmpty)
    }

    private static func slips() async {
        let s = VoiceStage()
        s.voice.press()
        await s.wait(0.07)
        s.voice.release()
        await s.wait()
        expect("let go before the microphone was on", s.model.voicePhase == .note(.nothingHeard))
        await s.hold()
        s.voice.cancel()
        expect("Esc drops it", s.model.voicePhase == .idle && !s.microphone.isOn && s.ear.isClosed)
        s.voice.release()
        expect("and letting go then is no tap", s.taps == 0 && s.asked.isEmpty)
        await s.say("Notes kholo")
        expect("the next hold works", s.asked == ["Notes kholo"])
    }

    private static func longHold() async {
        let s = VoiceStage()
        await s.hold()
        await s.wait(0.4)
        expect("a very long hold ends by itself", !s.microphone.isOn && s.ear.isReleased)
        await s.hear(.final("Mail kholo aur sab delete karo."))
        expect("its words wait in the bar to be sent by hand", s.asked.isEmpty && s.model.typed == "Mail kholo aur sab delete karo" && s.model.voicePhase == .note(.tooLong))
        s.voice.release()
        expect("and letting go is no tap", s.taps == 0)
    }

    private static func troubles() async {
        for what in [VoiceTrouble.offline, .wrongKey, .dropped] {
            let s = VoiceStage()
            await s.hold()
            await s.hear(.trouble(what))
            expect("\(what) in the middle is said", s.model.trouble == .voice(what) && !s.microphone.isOn && s.model.voicePhase == .idle)
            s.voice.release()
            expect("\(what): nothing is asked", s.taps == 0 && s.asked.isEmpty)
            s.voice.press()
            expect("\(what): the next press clears it", s.model.trouble == nil)
            s.voice.release()
        }
        let slow = VoiceStage()
        await slow.hold()
        slow.voice.release()
        await slow.wait(0.25)
        expect("words that never come", slow.model.trouble == .voice(.slow))

        let none = VoiceStage()
        none.microphone.broken = .noMicrophone
        none.voice.press()
        await none.wait()
        none.voice.release()
        expect("a tap needs no microphone", none.taps == 1 && none.model.trouble == nil)
        none.voice.press()
        await none.wait(0.08)
        expect("a hold without one says so", none.model.trouble == .voice(.noMicrophone))
        none.voice.release()

        let mute = VoiceStage()
        mute.voice.press()
        await mute.wait(0.25)
        expect("a microphone that gives nothing", mute.model.trouble == .voice(.silentMicrophone))

        let gone = VoiceStage()
        await gone.hold()
        gone.microphone.fail(.microphoneLost)
        await gone.wait()
        expect("a microphone that goes away", gone.model.trouble == .voice(.microphoneLost) && gone.ear.isClosed)

        expect("a refused key is known", VoiceTrouble(code: "speech_refused", status: 403) == .wrongKey && VoiceTrouble(code: "invalid_subscription_key", status: nil) == .wrongKey)
        expect("no network is known", VoiceTrouble(code: "unreachable", status: nil) == .offline)
    }

    private static func denied() async {
        let s = VoiceStage(allowed: false)
        s.voice.press()
        s.voice.release()
        expect("without permission a tap still opens the bar", s.taps == 1 && s.model.trouble == nil)
        s.voice.press()
        await s.wait(0.08)
        expect("a hold asks for the permission", s.model.trouble == .permission(.microphone) && s.microphone.starts == 0)
        s.voice.release()
        s.model.typed = "Safari kholo"
        s.model.send()
        expect("typing works without it", s.asked == ["Safari kholo"])
    }

    private static func replaced() async {
        let s = VoiceStage()
        await s.hold()
        s.voice.release()
        await s.hold()
        s.ears[0].onEvent?(.final("Safari kholo"))
        await s.wait()
        expect("an older hold cannot speak into a newer one", s.asked.isEmpty && s.model.voicePhase == .hearing)
        s.voice.release()
        await s.hear(.final("Notes kholo"))
        expect("the newer one counts", s.asked == ["Notes kholo"])
    }

    private static func ask(_ s: VoiceStage) async -> Task<Question.Answer, Never> {
        let asking = s.model.asking
        let answer = Task { await asking.ask(Question(text: "Send?", yes: "Haan", no: "Nahi")) }
        await s.wait()
        return answer
    }

    private static func answers() async {
        for (words, wanted) in [("Haan.", Question.Answer.yes), ("Haan haan.", .yes), ("Yes.", .yes), ("हाँ।", .yes), ("Nahi.", .no), ("No.", .no), ("नहीं।", .no)] {
            let s = VoiceStage(), answer = await ask(s)
            await s.say(words)
            let open = s.model.question != nil
            if open { s.model.answer(.none) }
            let got = await answer.value
            expect("“\(words)” to a question", got == wanted && !open && s.asked.isEmpty, "\(got)")
        }
        for words in ["Okay.", "Ha.", "Huh.", "Haan nahi.", "Hmm.", "Yes no."] {
            let s = VoiceStage(), answer = await ask(s)
            await s.say(words)
            expect("“\(words)” is no answer, and the question stays", s.model.question != nil && s.model.voicePhase == .note(.unclearAnswer) && s.asked.isEmpty)
            s.model.answer(.no)
            _ = await answer.value
        }
        let s = VoiceStage(), answer = await ask(s)
        await s.hold(loud: false)
        s.voice.release()
        await s.wait()
        expect("silence is no answer", s.model.question != nil)
        s.model.answer(.no)
        _ = await answer.value
    }

    private static func lateAnswers() async {
        let s = VoiceStage()
        await s.hold()
        let answer = await ask(s)
        s.voice.release()
        await s.hear(.final("Haan."))
        expect("a yes from before the question does not answer it", s.model.question != nil && s.model.voicePhase == .note(.questionGone) && s.asked.isEmpty)
        await s.hold()
        s.model.answer(.no)
        _ = await answer.value
        s.voice.release()
        await s.hear(.final("Haan."))
        expect("a yes to a question that is gone does nothing", s.asked.isEmpty && s.model.voicePhase == .note(.questionGone))
        let first = await ask(s)
        await s.hold()
        s.model.answer(.no)
        let second = await ask(s)
        s.voice.release()
        await s.hear(.final("Yes."))
        expect("a yes to one question is not one to the next", s.model.question != nil)
        s.model.answer(.no)
        _ = await (first.value, second.value)
    }

    private static func stops() async {
        for words in ["Ruko.", "Stop.", "रुको।"] {
            let s = VoiceStage()
            s.model.local = Task { try? await Task.sleep(for: .seconds(5)) }
            s.model.run = Run("Safari kholo")
            await s.say(words)
            expect("“\(words)” stops what is going on", s.model.local == nil && s.model.run?.outcome == .stopped && s.asked.isEmpty)
        }
        let s = VoiceStage(), answer = await ask(s)
        s.model.local = Task { try? await Task.sleep(for: .seconds(5)) }
        await s.say("Ruko.")
        let got = await answer.value
        expect("“Ruko” to a question is a no", got == .no && s.model.question == nil)
    }

    private static func drafts() async {
        let s = VoiceStage()
        s.model.typed = "half a tho"
        await s.say("Notes kholo.")
        expect("a half-typed text is still there", s.asked == ["Notes kholo"] && s.model.typed == "half a tho")
        expect("a question mark is kept", Voice.tidy("Kya time hua?") == "Kya time hua?" && Voice.tidy("सफ़ारी खोलो।") == "सफ़ारी खोलो" && Voice.tidy("wait...") == "wait...")
    }

    /// What is begun as the words come in; the last ones have settled when they end in "|".
    private static func whileTalking() {
        for (words, wanted) in [
            (["open", "open Chrome", "open Chrome and", "open Chrome and search for lofi"], ["open Google Chrome"]),
            (["open Chrome|"], ["open Google Chrome"]), (["open Chrome"], []), (["Chrome kholo aur"], ["open Google Chrome"]),
            (["Theek hai, ab Chrome kholo aur phir uspe meri profile"], ["open Google Chrome"]),
            (["Safari kholo aur", "Safari kholo aur YouTube kholo aur"], ["open Safari", "visit https://www.youtube.com"]),
            (["open Chrome and open Notes|"], ["open Google Chrome", "open Notes"]),
            (["Chrome Colo", "Chrome Colo or"], ["open Google Chrome"]), (["YouTube holo or Lofi"], ["visit https://www.youtube.com"]), (["open Chrome or Safari|"], []),
            (["open Chrome settings|"], []), (["Chrome mat kholo|"], []), (["don't open Chrome and"], []), (["Chrome band karo aur"], []),
            (["Notes mein likho aur Chrome kholo|"], []), (["Priya ko hi bhejo aur"], []), (["Send button dabao aur"], []), (["search for lofi on YouTube|"], ["visit https://www.youtube.com/results?search_query=lofi"]),
            (["open Safari and", "open Chrome and open Notes and"], ["open Safari"]),
        ] {
            var start = Headstart(apps: SampleApps.index), got: [String] = []
            for word in words { while let command = start.next(word.replacingOccurrences(of: "|", with: ""), settled: word.hasSuffix("|")) { got.append("\(command)") } }
            expect("while talking: \(words)", got == wanted, "\(got)")
        }
    }

    private static func headstarts() async {
        let s = VoiceStage()
        var begun: [String] = []
        s.model.insteadEarly = { begun.append("\($0)") }
        await s.hold()
        await s.hear(.words("YouTube"))
        expect("a name alone begins nothing", begun.isEmpty)
        await s.hear(.words("YouTube kholo aur"))
        expect("a site opens while the key is still down", begun == ["visit https://www.youtube.com"] && s.model.voicePhase.isHeld, "\(begun)")
        await s.hear(.words("YouTube kholo aur GitHub kholo"))
        expect("the last part waits for a pause", begun.count == 1)
        s.voice.release()
        await s.hear(.words("YouTube kholo aur GitHub kholo aur"))
        expect("nothing more is begun once the key is up", begun.count == 1)
        await s.hear(.final("YouTube kholo aur GitHub kholo."))
        expect("the whole request still comes", s.asked == ["YouTube kholo aur GitHub kholo"] && s.model.early == nil)

        let asked = VoiceStage(), answer = await ask(asked)
        asked.model.insteadEarly = { begun.append("\($0)") }
        await asked.hold()
        await asked.hear(.words("GitHub kholo aur"))
        expect("nothing is begun while a question is open", begun.count == 1)
        asked.voice.cancel()
        asked.model.answer(.no)
        _ = await answer.value
    }

    /// The shape the microphone hands sound over in.
    private static func pieces() {
        let pcm = MadeUpMicrophone.piece(6000)
        var layout = AudioStreamBasicDescription(mSampleRate: 16_000, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked, mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0)
        var format: CMAudioFormatDescription?, block: CMBlockBuffer?, sample: CMSampleBuffer?
        CMAudioFormatDescriptionCreate(allocator: nil, asbd: &layout, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &format)
        CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: pcm.count, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: pcm.count, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block)
        pcm.withUnsafeBytes { _ = CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block!, offsetIntoDestination: 0, dataLength: pcm.count) }
        CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: block!, formatDescription: format!, sampleCount: 320, presentationTimeStamp: .zero, packetDescriptions: nil, sampleBufferOut: &sample)
        expect("sound comes out of macOS’s buffers whole", sample.flatMap(Microphone.pcm(of:)) == pcm)
    }
}
