// The falcon's menu: a small sheet of the same glass as the bar. It comes out of the falcon,
// its rows a moment behind it, and goes back faster than it came. The lit row sits in a shallow
// dip in the glass, which slides from row to row.

import SwiftUI

struct MenuCard: View {
    @ObservedObject var menu: FalconMenu
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Rows report where they are in here, which the card's own growing does not disturb.
    private static let space = "menu"
    private static let padding: CGFloat = 5
    private static let rowCorner: CGFloat = 9

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(menu.choices.enumerated()), id: \.element.id) { number, choice in
                row(choice)
                    .padding(.top, choice.apart ? 5 : 0)
                    .opacity(menu.isOpen ? 1 : 0)
                    .offset(y: menu.isOpen || reduceMotion ? 0 : 4)
                    .animation(menu.isOpen ? .rise.delay(0.03 * Double(number + 1)) : .leave, value: menu.isOpen)
            }
        }
        .padding(Self.padding)
        .fixedSize()
        .background(alignment: .topLeading) { dip }
        .coordinateSpace(.named(Self.space))
        .glass(radius: Self.rowCorner + Self.padding, lift: 12)
        .scaleEffect(menu.isOpen || reduceMotion ? 1 : 0.7, anchor: menu.root)
        .opacity(menu.isOpen ? 1 : 0)
        .animation(menu.isOpen ? .unfold : .leave, value: menu.isOpen)
        .animation(reduceMotion ? nil : .settle, value: menu.lit)
        .padding(Metrics.margin)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Baaz menu")
    }

    @ViewBuilder private var dip: some View {
        if let lit = menu.lit, let row = menu.rows[lit] {
            Color.clear
                .inset(radius: Self.rowCorner)
                .frame(width: row.width, height: row.height)
                .offset(x: row.minX, y: row.minY)
                .transition(.opacity)
        }
    }

    private func row(_ choice: MenuChoice) -> some View {
        MenuRow(choice: choice, lit: menu.lit == choice.id) { menu.choose(choice.id) }
            .onHover { inside in
                if inside { menu.lit = choice.id } else if menu.lit == choice.id { menu.lit = nil }
            }
            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(Self.space)) }) { menu.rows[choice.id] = $0 }
    }
}
