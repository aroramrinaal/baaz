// Calendar: tomorrow afternoon, and the event Baaz adds to it.

import SwiftUI

struct CalendarWindow: View {
    var isFront = true
    /// What Baaz adds at five, once it has.
    var added: String?

    private static let hour: CGFloat = 34

    var body: some View {
        DemoWindow(.calendar, isFront: isFront) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Tomorrow").font(.system(size: 17, design: .serif)).foregroundStyle(Palette.ink)
                VStack(spacing: 0) {
                    slot("3 PM") { event("Design review", tint: Palette.well, edge: Palette.softInk) }
                    slot("4 PM") {}
                    slot("5 PM") {
                        if let added {
                            event(added, tint: Palette.amber.opacity(0.18), edge: Palette.amber)
                                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .leading)))
                        }
                    }
                }
            }
            .padding(.horizontal, 14).padding(.top, 12)
        }
        .animation(.unfold, value: added)
    }

    private func slot(_ time: String, @ViewBuilder _ event: () -> some View) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(time).font(.system(size: 10)).monospacedDigit().foregroundStyle(Palette.softInk).frame(width: 30, alignment: .trailing)
            ZStack(alignment: .topLeading) {
                Rectangle().fill(Palette.edge).frame(height: 1)
                event().padding(.top, 3)
            }
            .padding(.top, 6)
        }
        .frame(height: Self.hour, alignment: .top)
    }

    private func event(_ title: String, tint: Color, edge: Color) -> some View {
        HStack(spacing: 6) {
            Capsule().fill(edge).frame(width: 3)
            Text(title).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Palette.ink).lineLimit(1)
        }
        .padding(4)
        .frame(maxWidth: .infinity, minHeight: 24, maxHeight: 24, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(tint))
    }
}
