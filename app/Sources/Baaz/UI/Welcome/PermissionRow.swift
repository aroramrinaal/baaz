// One thing Baaz needs: why, and whether it has it.

import SwiftUI

struct PermissionRow: View {
    let permission: Permission, granted: Bool

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: permission.symbol)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Palette.ink)
                .frame(width: 36, height: 36)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Palette.well))
            VStack(alignment: .leading, spacing: 2) {
                Text(permission.title).font(.system(size: 13.5, weight: .medium)).foregroundStyle(Palette.ink)
                Text(permission.why).font(.system(size: 11.5)).foregroundStyle(Palette.softInk).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            state
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(Color.black.opacity(0.03)))
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var state: some View {
        if granted {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 18)).foregroundStyle(Palette.ink)
                .transition(.scale.combined(with: .opacity)).accessibilityLabel("Ready")
        } else if permission == .key {
            Text("Not set").font(.system(size: 11.5, weight: .medium)).foregroundStyle(Palette.softInk)
        } else {
            PillButton(title: "Allow") { permission.ask() }
        }
    }
}
