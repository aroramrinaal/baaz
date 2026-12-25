// The three buttons Baaz uses: a round one in the bar, a pill with words, a quiet icon.

import SwiftUI

struct RoundButton: View {
    let symbol: String, help: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 34, height: 34)
                .background(Circle().fill(Palette.coal))
                .overlay(Circle().strokeBorder(.white.opacity(0.14)))
                .contentShape(Circle())
        }
        .buttonStyle(Pressable())
        .help(help)
        .accessibilityLabel(help)
    }
}

struct PillButton: View {
    enum Look { case coal, paper }
    let title: String
    var symbol: String?
    var look = Look.coal
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let symbol { Image(systemName: symbol).font(.system(size: 9, weight: .bold)) }
                Text(title).font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(look == .coal ? .white : Palette.ink)
            .padding(.horizontal, 13).padding(.vertical, 7)
            .background(Capsule().fill(look == .coal ? Palette.coal : Palette.paper))
            .overlay(Capsule().strokeBorder(look == .coal ? .white.opacity(0.14) : Palette.edge))
            .contentShape(Capsule())
        }
        .buttonStyle(Pressable())
    }
}

struct QuietButton: View {
    let symbol: String, help: String
    var action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Palette.softInk)
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.black.opacity(hover ? 0.1 : 0)))
                .contentShape(Circle())
        }
        .buttonStyle(Pressable())
        .onHover { hover = $0 }
        .help(help)
        .accessibilityLabel(help)
    }
}

private struct Pressable: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.settle, value: configuration.isPressed)
    }
}
