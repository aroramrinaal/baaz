// A pill button with words, either coal or paper, with an optional symbol before the title.

import SwiftUI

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
