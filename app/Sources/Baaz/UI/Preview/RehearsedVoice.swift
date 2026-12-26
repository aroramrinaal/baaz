// The voice's states for `Baaz preview --state …`, held still with made-up words and no microphone.

import Foundation

@MainActor enum RehearsedVoice {
    static let states = ["opening", "listening", "hearing", "loud", "hindi", "long", "finishing", "nothing", "unclear", "answering", "talkover", "nomic", "micdenied", "offline"]
    private static let long = "Chrome kholo, Gmail में जाओ, Priya को mail लिखो कि कल की meeting शाम पाँच बजे है, और साथ में last week का report भी attach कर दो, फिर मुझे दिखाओ send करने से पहले, okay"

    /// Whether there is such a state.
    static func hold(_ state: String, _ model: Model) -> Bool {
        let voice = model.voice
        switch state {
        case "opening": voice.pose(.opening)
        case "listening": voice.pose(.listening)
        case "hearing": voice.pose(.hearing, words: "Safari kholo aur naya", level: 0.45)
        case "loud": voice.pose(.hearing, level: 0.95)
        case "hindi": voice.pose(.hearing, words: "सफ़ारी खोलो और दिल्ली का मौसम बताओ, फिर WhatsApp खोलो", level: 0.7)
        case "long": voice.pose(.hearing, words: long, level: 0.6)
        case "finishing": voice.pose(.finishing, words: "Safari kholo aur naya tab kholo")
        case "nothing": voice.pose(.note(.nothingHeard))
        case "unclear": ask(model); voice.pose(.note(.unclearAnswer))
        case "answering": ask(model); voice.pose(.hearing, words: "Haan", level: 0.5)
        case "talkover": work(model); voice.pose(.hearing, words: "Ruko", level: 0.8)
        case "nomic": model.trouble = .voice(.noMicrophone)
        case "micdenied": model.trouble = .permission(.microphone)
        case "offline": model.trouble = .voice(.offline)
        default: return false
        }
        return true
    }

    private static func work(_ model: Model) {
        model.run = Run("Mummy ko WhatsApp par photo bhejo", at: .now.addingTimeInterval(-6))
        model.state = .working
        if let move = Narrator.move("«click!480,60»", number: 0, in: "WhatsApp") { model.run?.add(move) }
    }

    private static func ask(_ model: Model) {
        work(model)
        Task { _ = await model.asking.ask(Question(text: "WhatsApp mein “Send” dabaa doon?", yes: "Haan", no: "Nahi")) }
    }
}
