// Notes: a packing list, and the line Baaz types at the end of it.

import SwiftUI

struct NotesWindow: View {
    var isFront = true
    /// With room for the plan beside the list.
    var isWide = false
    /// What Baaz types, once it does.
    var added: String?

    private static let packing = [("Train tickets", true), ("Hotel near Hawa Mahal", true), ("Camera and charger", false)]

    var body: some View {
        DemoWindow(.notes, isFront: isFront) {
            HStack(alignment: .top, spacing: 24) {
                list
                if isWide { plan }
            }
            .padding(.horizontal, 16).padding(.top, 12)
        }
        .animation(.settle, value: added)
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Jaipur trip").font(.system(size: 17, design: .serif)).foregroundStyle(Palette.ink)
            ForEach(Self.packing, id: \.0) { item, done in
                line(done: done) { Text(item).foregroundStyle(done ? Palette.softInk : Palette.ink) }
            }
            if let added {
                line(done: false) { TypedWords(text: added, every: 0.07).foregroundStyle(Palette.ink) }.transition(.opacity)
            }
        }
    }

    private static let days = [("Friday", "Evening train, 6:05 PM. Dinner near the station."),
                               ("Saturday", "Amber Fort early, before the crowd. Block printing in the afternoon."),
                               ("Sunday", "Lassi, bazaar, and the 4 PM train home.")]

    private var plan: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Self.days, id: \.0) { day, what in
                VStack(alignment: .leading, spacing: 2) {
                    Text(day).font(.system(size: 12, weight: .semibold)).foregroundStyle(Palette.ink)
                    Text(what).font(.system(size: 12)).foregroundStyle(Palette.softInk).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.top, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func line(done: Bool, @ViewBuilder _ words: () -> some View) -> some View {
        HStack(spacing: 8) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle").font(.system(size: 13)).foregroundStyle(done ? Palette.ink : Palette.softInk)
            words().font(.system(size: 12)).lineLimit(1)
        }
        .frame(height: 16)
    }
}
