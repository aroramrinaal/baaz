// Reminders, as far as the tour needs it: a short list, and the one Baaz adds to it.

import SwiftUI

struct RemindersWindow: View {
    /// Whether Baaz has added its reminder yet.
    let added: Bool

    static let title = "Call Priya", time = "Tomorrow, 9:00 AM"

    var body: some View {
        DemoWindow(.reminders) {
            VStack(alignment: .leading, spacing: 6) {
                Text("This week").font(.system(size: 17, design: .serif)).foregroundStyle(Palette.ink).padding(.bottom, 4)
                if added { new.transition(.opacity.combined(with: .offset(y: -8))) }
                row("Pay the electricity bill", "Friday")
                row("Send Aarav the photos", "Saturday")
                row("Book the dentist", "Next Monday")
            }
            .padding(.horizontal, 24).padding(.top, 10)
        }
        .animation(.unfold, value: added)
    }

    /// Lit for as long as it is new, the way Baaz marks what it has done on the screen.
    private var new: some View {
        row(Self.title, Self.time)
            .padding(.horizontal, 8)
            .inset(radius: 10, tint: Palette.amber.opacity(0.1))
            .padding(.horizontal, -8)
    }

    private func row(_ title: String, _ time: String) -> some View {
        HStack(spacing: 10) {
            Circle().strokeBorder(Palette.softInk.opacity(0.6), lineWidth: 1.2).frame(width: 15, height: 15)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Palette.ink)
                Text(time).font(.system(size: 10.5)).foregroundStyle(Palette.softInk)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
    }
}
