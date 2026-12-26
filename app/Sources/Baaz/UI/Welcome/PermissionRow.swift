// One thing Baaz needs: why, and whether it has it.

import SwiftUI

struct PermissionRow: View {
    let permission: Permission, granted: Bool
    var recheck: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            words
            if permission == .key, !granted { KeyField(saved: recheck).padding(.leading, 49).transition(.opacity) }
        }
        .padding(12)
        .inset(radius: 15, tint: .white.opacity(0.3))
        .accessibilityElement(children: .contain)
    }

    private var words: some View {
        HStack(spacing: 13) {
            Image(systemName: permission.symbol)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Palette.ink)
                .frame(width: 36, height: 36)
                .inset(radius: 10)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(permission.title).font(.system(size: 13.5, weight: .medium)).foregroundStyle(Palette.ink)
                    if permission.isOptional { Text("Optional").font(.system(size: 11)).foregroundStyle(Palette.softInk) }
                }
                Text(permission.why).font(.system(size: 11.5)).foregroundStyle(Palette.softInk).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            state
        }
    }

    @ViewBuilder private var state: some View {
        if granted {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 18)).foregroundStyle(Palette.ink)
                .transition(.scale.combined(with: .opacity)).accessibilityLabel("Ready")
        } else if permission != .key {
            PillButton(title: "Allow") { permission.ask() }
        }
    }
}
