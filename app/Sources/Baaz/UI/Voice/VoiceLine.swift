// The middle of the bar while Baaz listens: a hint until there are words, then the words, and a line of
// light under them while the last ones are on their way.

import SwiftUI

struct VoiceLine: View {
    @ObservedObject var voice: Voice

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if case .note(let note) = voice.phase {
                hint(note.text)
            } else if voice.words.isEmpty {
                hint(voice.phase == .finishing ? "One moment…" : voice.phase == .opening ? "Just a moment…" : "I’m listening…")
            } else {
                SpokenWords(text: voice.words)
            }
            if voice.phase == .finishing { LightLine().transition(.opacity) }
        }
        .padding(.vertical, 12)
        .animation(.settle, value: voice.phase)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .onChange(of: voice.phase) { _, phase in
            // Only once the microphone is off, or it would hear VoiceOver.
            if case .note(let note) = phase { AccessibilityNotification.Announcement(note.text).post() }
        }
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(VoiceStyle.font)
            .foregroundStyle(VoiceStyle.hint)
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
            .transition(.opacity)
    }

    private var label: String {
        switch voice.phase {
        case .idle: ""
        case .opening: "Turning on the microphone"
        case .listening: "Listening"
        case .hearing: voice.words.isEmpty ? "Hearing you" : "Hearing: \(voice.words)"
        case .finishing: "Finishing: \(voice.words)"
        case .note(let note): note.text
        }
    }
}
