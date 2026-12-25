import SwiftUI

/// The pill at the top of the screen, in glass, as small as it can be: what to do, and stop while it works.
/// It widens while you type. Under it, for a while, what was asked or what it answers.
/// The × (on hover) pauses, and quits when paused.
struct Pill: View {
    @ObservedObject var model: Model
    @FocusState private var focused: Bool
    @State private var hover = false

    private var wide: Bool { focused || !model.typed.isEmpty }
    private var working: Bool { model.state == .working }
    private let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
    private let card = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        GlassEffectContainer(spacing: 10) {
            VStack(spacing: 8) {
                field
                if !model.result.isEmpty { result } else if let chip = model.chip { self.chip(chip.text, isProblem: chip.isProblem) }
            }
            .padding(14)
        }
        .fixedSize()
        .onGeometryChange(for: CGSize.self, of: { $0.size }) { Panel.fit($0) }
        .environment(\.colorScheme, .dark)
        .animation(.spring(response: 0.32, dampingFraction: 0.86), value: wide)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: working)
        .animation(.easeOut(duration: 0.2), value: model.chip?.text)
        .animation(.easeOut(duration: 0.2), value: model.result)
        .contextMenu { Button("Quit Baaz") { NSApp.terminate(nil) } }
    }

    private var field: some View {
        HStack(alignment: model.typed.count > 44 ? .bottom : .center, spacing: 10) {
            TextField("", text: $model.typed, prompt: Text("Ask Baaz").foregroundStyle(.white.opacity(0.55)), axis: .vertical)
                .textFieldStyle(.plain).font(.system(size: 14)).foregroundStyle(.white.opacity(0.92))
                .lineLimit(1...8).focused($focused).focusEffectDisabled()
                .onSubmit { focused = false; model.send() }
            if working {
                Button { model.stop() } label: {
                    RoundedRectangle(cornerRadius: 2.5, style: .continuous).fill(.black).frame(width: 9, height: 9)
                        .frame(width: 26, height: 26).background(Circle().fill(.white))
                }
                .buttonStyle(.plain).help("Stop (Esc)").transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .padding(.leading, 16).padding(.trailing, working ? 7 : 16).padding(.vertical, 7)
        .frame(width: wide ? 430 : 250).frame(minHeight: 40)
        .contentShape(shape).onTapGesture { Panel.window?.makeKey(); focused = true }
        .background(shape.fill(.black.opacity(0.42))).glassEffect(.regular.tint(.black.opacity(0.5)), in: shape)
        .overlay(shape.strokeBorder(Color(red: 0.15, green: 0.45, blue: 0.86), lineWidth: 2).opacity(focused ? 1 : 0))
        .overlay(alignment: .topLeading) { if hover { closeButton } }
        .onHover { inside in withAnimation(.easeOut(duration: 0.12)) { hover = inside } }
        .help(model.timing)
    }

    private var closeButton: some View {
        Button { model.close() } label: {
            Image(systemName: "xmark").font(.system(size: 9, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                .frame(width: 22, height: 22).contentShape(Circle())
        }
        .buttonStyle(.plain).background(Circle().fill(.black.opacity(0.42))).glassEffect(.regular.tint(.black.opacity(0.5)), in: Circle())
        .offset(x: -7, y: -7).help(model.state == .off ? "Quit Baaz" : "Pause: nothing leaves this Mac").transition(.opacity)
    }

    private var result: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: model.failed ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                .font(.system(size: 13)).foregroundStyle(model.failed ? Color.orange : Color.green)
            Text(model.result).font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.92))
                .lineLimit(14).multilineTextAlignment(.leading).textSelection(.enabled)
                .frame(width: Pill.width(model.result, .systemFont(ofSize: 13, weight: .medium), most: 330), alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            Button { model.result = "" } label: {
                Image(systemName: "xmark").font(.system(size: 8, weight: .bold)).foregroundStyle(.white.opacity(0.6))
                    .frame(width: 16, height: 16).contentShape(Circle())
            }
            .buttonStyle(.plain).help("Close").alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
        }
        .padding(.leading, 14).padding(.trailing, 8).padding(.vertical, 10)
        .background(card.fill(.black.opacity(0.42))).glassEffect(.regular.tint(.black.opacity(0.5)), in: card)
        .transition(.opacity.combined(with: .offset(y: -6)))
    }

    private func chip(_ text: String, isProblem: Bool) -> some View {
        Text(text).font(.system(size: 12, weight: .semibold)).foregroundStyle(isProblem ? Color.orange : Color.white.opacity(0.85))
            .lineLimit(4).truncationMode(.tail).multilineTextAlignment(.center)
            .frame(width: Pill.width(text, .systemFont(ofSize: 12, weight: .semibold), most: 350))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14).padding(.vertical, 6)
            .background(card.fill(.black.opacity(0.42))).glassEffect(.regular.tint(.black.opacity(0.5)), in: card)
            .transition(.opacity.combined(with: .offset(y: -6)))
    }

    /// How wide a text is on one line, at most `most` (then it wraps): every text here gets a width of
    /// its own, or its height comes out as if it were one line.
    static func width(_ text: String, _ font: NSFont, most: CGFloat) -> CGFloat {
        let box = (text as NSString).boundingRect(with: CGSize(width: 100_000, height: 100_000), options: [.usesLineFragmentOrigin], attributes: [.font: font])
        return min(most, ceil(box.width) + 2)
    }
}
