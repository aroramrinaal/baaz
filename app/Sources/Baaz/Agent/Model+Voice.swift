// What was said is put where typing goes and sent the same way. Only answers to a question are looked at
// first, because a yes must have been said to the very question that is open.

import Foundation

extension Model {
    func hearVoice() {
        voice.onPhase = { [weak self] phase in
            guard let self else { return }
            self.voicePhase = phase
            if phase == .opening { self.dropEarly() }
            // "No, wait" has to stop the next click, before anybody knows that these are the words.
            if phase.isHeld { self.hold(.talking) } else if phase != .finishing { self.later { $0.letGo(.talking) } }
            // Final words, if there are any, come right after this and take what was begun with them.
            if !phase.isHeld, phase != .finishing { DispatchQueue.main.async { MainActor.assumeIsolated { self.leaveEarly() } } }
            if phase == .opening, self.trouble?.isAboutVoice == true { self.trouble = nil }
        }
        voice.onWords = { [weak self] in self?.hearSoFar($0) }
        voice.openQuestion = { [weak self] in self?.question?.id }
        voice.onTrouble = { [weak self] in self?.trouble = $0 }
        voice.onSaid = { [weak self] in self?.take($0) }
    }

    func take(_ said: Voice.Said) {
        if said.tooLong {
            typed = said.text
            return voice.say(.tooLong)
        }
        let isCommand = RuleReader(apps: AppShelf.shared.index).read(said.text) != nil
        switch SpokenAnswer.judge(said.text, asked: said.question, open: question?.id, isCommand: isCommand) {
        case .unclear: voice.say(.unclearAnswer)
        case .late: voice.say(.questionGone)
        case .answer, .request:
            let draft = typed
            typed = said.text
            send()
            if typed.isEmpty { typed = draft }
        }
    }
}
