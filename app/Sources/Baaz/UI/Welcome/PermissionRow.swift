// One thing Baaz needs: why, and whether it has it.

import SwiftUI

struct PermissionRow: View {
    let permission: Permission, granted: Bool

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Palette.ink)
                .frame(width: 36, height: 36)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Palette.well))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13.5, weight: .medium)).foregroundStyle(Palette.ink)
                Text(why).font(.system(size: 11.5)).foregroundStyle(Palette.softInk).fixedSize(horizontal: false, vertical: true)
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

    private var symbol: String {
        switch permission {
        case .screen: "rectangle.dashed.badge.record"
        case .control: "cursorarrow.rays"
        case .key: "key"
        }
    }

    private var title: String {
        switch permission {
        case .screen: "Screen Recording"
        case .control: "Accessibility"
        case .key: "Sarvam key"
        }
    }

    private var why: String {
        switch permission {
        case .screen: "To see your screen while it works. Pictures go to Sarvam’s model, only while you have a request running."
        case .control: "To click and type for you. Esc stops it at any time."
        case .key: "Start Baaz from a terminal where SARVAM_API_KEY is set."
        }
    }
}
