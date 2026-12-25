// One choice in the falcon's menu. When it is lit, its symbol takes the colour
// of the falcon's eye; the dip it then sits in is the card's.

import SwiftUI

struct MenuRow: View {
    let choice: MenuChoice, lit: Bool
    var act: () -> Void

    var body: some View {
        Button(action: act) {
            HStack(spacing: 7) {
                Image(systemName: choice.symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(lit ? Palette.amber : Palette.softInk)
                    .frame(width: 16)
                    .accessibilityHidden(true)
                Text(choice.title)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Palette.ink)
            }
            .padding(.leading, 7).padding(.trailing, 11)
            .frame(maxWidth: .infinity, minHeight: 27, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .focusEffectDisabled()
    }
}
