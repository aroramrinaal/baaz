// Where a Sarvam key is pasted. It is checked with Sarvam first, then kept in the Keychain.

import SwiftUI

struct KeyField: View {
    var saved: () -> Void
    @State private var key = ""
    @State private var problem = ""
    @State private var checking = false
    @FocusState private var focused: Bool

    private var trimmed: String { key.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                SecureField("", text: $key, prompt: Text("Paste your key").foregroundStyle(Palette.softInk))
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Palette.ink)
                    .tint(Palette.amber)
                    .focused($focused)
                    .focusEffectDisabled()
                    .onSubmit(save)
                    .accessibilityLabel("Sarvam key")
                    .padding(.horizontal, 13).frame(height: 30)
                    .inset(in: Capsule(), tint: .white.opacity(0.55))
                    .contentShape(Capsule())
                    .onTapGesture { focused = true }
                PillButton(title: checking ? "Checking…" : "Save", action: save)
                    .disabled(trimmed.isEmpty || checking)
                    .opacity(trimmed.isEmpty || checking ? 0.45 : 1)
            }
            if problem.isEmpty {
                SwiftUI.Link("Get a key from Sarvam", destination: URL(string: "https://dashboard.sarvam.ai")!)
                    .font(.system(size: 11.5, weight: .medium)).foregroundStyle(Palette.ink).padding(.leading, 13)
            } else {
                Text(problem).font(.system(size: 11.5)).foregroundStyle(Palette.alarm)
                    .fixedSize(horizontal: false, vertical: true).padding(.leading, 13)
            }
        }
        .onChange(of: key) { problem = "" }
    }

    private func save() {
        let key = trimmed
        guard !key.isEmpty, !checking else { return }
        checking = true
        Task {
            defer { checking = false }
            switch await KeyCheck.ask(key) {
            case .unknown: problem = "Sarvam doesn’t know this key. Check that you copied all of it."
            case .noAnswer: problem = "Sarvam can’t be reached just now. Check your internet and try again."
            case .known:
                guard await SarvamKey.keep(key) else { problem = "The Keychain didn’t take the key. Try again."; return }
                self.key = ""
                saved()
            }
        }
    }
}
