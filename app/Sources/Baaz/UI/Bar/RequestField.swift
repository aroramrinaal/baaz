// Where you ask. The hint changes language every few seconds, since any of them will do.

import SwiftUI

struct RequestField: View {
    @ObservedObject var model: Model
    @FocusState private var focused: Bool
    @State private var hint = 0

    private static let hints = ["Ask Baaz anything…", "बाज़ को काम बताइए…", "Kya karna hai? Bas likh do…", "Or hold ⌥Space and talk…"]

    var body: some View {
        TextField("", text: $model.typed, axis: .vertical)
            .accessibilityLabel("Ask Baaz")
            .textFieldStyle(.plain)
            .font(.system(size: 15))
            .foregroundStyle(Palette.ink)
            .tint(Palette.amber)
            .lineLimit(1...6)
            .focused($focused)
            .focusEffectDisabled()
            .onSubmit { model.send() }
            .onExitCommand { Panel.fold() }
            .overlay(alignment: .leading) { if model.typed.isEmpty { placeholder } }
            .padding(.vertical, 14)
            .contentShape(Rectangle())
            .onTapGesture { Panel.summon() }
            .onAppear { focused = model.composing }
            .onChange(of: model.composing) { _, composing in focused = composing }
            .task(id: model.typed.isEmpty) {
                while model.typed.isEmpty, (try? await Task.sleep(for: .seconds(4))) != nil {
                    withAnimation(.easeInOut(duration: 0.35)) { hint = (hint + 1) % Self.hints.count }
                }
            }
    }

    private var placeholder: some View {
        Text(Self.hints[hint])
            .font(.system(size: 15))
            .foregroundStyle(Palette.softInk)
            .lineLimit(1)
            .id(hint)
            .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 7)), removal: .opacity.combined(with: .offset(y: -7))))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
