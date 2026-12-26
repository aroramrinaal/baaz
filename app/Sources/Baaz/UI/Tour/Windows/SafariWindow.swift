// Safari, as far as the tour needs it: the field at the top, what it offers as you type, and the
// page that comes of it.

import SwiftUI

struct SafariWindow: View {
    enum Phase: Comparable { case blank, typed, pointedAt, loaded }
    let phase: Phase

    static let typed = "Delhi", offer = "Delhi weather"
    /// Where the first offer is, from the window's top left corner: where the pointer clicks.
    static let offerSpot = CGPoint(x: 236, y: 52)

    var body: some View {
        DemoWindow {
            field
        } content: {
            ZStack(alignment: .top) {
                if phase == .loaded { weather.transition(.opacity.combined(with: .offset(y: 6))) } else { favourites.transition(.opacity) }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 16)
        }
        .overlay(alignment: .topLeading) {
            if phase == .typed || phase == .pointedAt { offers.offset(x: 56, y: 33).transition(.opacity.combined(with: .offset(y: -4))) }
        }
        .animation(.settle, value: phase)
    }

    private var field: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").font(.system(size: 10, weight: .medium)).foregroundStyle(Palette.softInk)
            switch phase {
            case .blank: Text("Search or enter website name").foregroundStyle(Palette.softInk)
            case .typed, .pointedAt: TypedWords(text: Self.typed, every: 0.09)
            case .loaded: Text(Self.offer)
            }
        }
        .font(.system(size: 12))
        .foregroundStyle(Palette.ink)
        .lineLimit(1)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, minHeight: 23, alignment: .leading)
        .inset(in: Capsule())
    }

    private var offers: some View {
        VStack(alignment: .leading, spacing: 0) {
            offer(Self.offer, lit: phase == .pointedAt)
            offer("Delhi metro map", lit: false)
        }
        .padding(4)
        .frame(width: 236)
        .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(.white.opacity(0.96)))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Palette.edge))
        .shadow(color: .black.opacity(0.12), radius: 9, y: 4)
    }

    private func offer(_ text: String, lit: Bool) -> some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass").font(.system(size: 9, weight: .medium)).foregroundStyle(Palette.softInk)
            Text(text).font(.system(size: 12)).foregroundStyle(Palette.ink)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, minHeight: 25, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(lit ? Palette.well : .clear))
    }

    private static let sites = [("envelope", "Mail"), ("map", "Maps"), ("newspaper", "News"), ("tram", "Trains"), ("cart", "Shopping"),
                                ("film", "Films"), ("book", "Reading"), ("cricket.ball", "Cricket"), ("fork.knife", "Recipes"), ("creditcard", "Bank")]

    private var favourites: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(58), spacing: 14), count: 5), spacing: 12) {
            ForEach(Self.sites, id: \.1) { symbol, name in
                VStack(spacing: 4) {
                    Image(systemName: symbol)
                        .font(.system(size: 15))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 38, height: 38)
                        .inset(radius: 10)
                    Text(name).font(.system(size: 10)).foregroundStyle(Palette.softInk)
                }
            }
        }
    }

    private static let hours = [("Now", "cloud.fog", "14°"), ("9 PM", "cloud.fog", "12°"), ("12 AM", "cloud.moon", "10°"), ("3 AM", "cloud.fog", "8°")]

    private var weather: some View {
        VStack(alignment: .leading, spacing: 18) {
            now
            Label("Dense fog likely tomorrow morning", systemImage: "eye")
                .font(.system(size: 12)).foregroundStyle(Palette.ink)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
                .inset(radius: 10)
        }
        .padding(.horizontal, 24)
    }

    private var now: some View {
        HStack(spacing: 14) {
            Image(systemName: "cloud.fog").font(.system(size: 30, weight: .light)).foregroundStyle(Palette.softInk)
            VStack(alignment: .leading, spacing: 0) {
                Text("14°").font(.system(size: 30, weight: .regular, design: .serif)).foregroundStyle(Palette.ink)
                Text("Delhi · Light fog").font(.system(size: 11.5)).foregroundStyle(Palette.softInk)
            }
            Spacer()
            HStack(spacing: 15) {
                ForEach(Self.hours, id: \.0) { hour, symbol, degrees in
                    VStack(spacing: 5) {
                        Text(hour).font(.system(size: 10)).foregroundStyle(Palette.softInk)
                        Image(systemName: symbol).font(.system(size: 13)).foregroundStyle(Palette.ink).frame(height: 15)
                        Text(degrees).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Palette.ink)
                    }
                }
            }
        }
    }
}
