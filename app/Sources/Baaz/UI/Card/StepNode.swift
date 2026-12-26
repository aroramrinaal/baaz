// One stop on the trail: its mark, its half of the line to either side, and its name.

import SwiftUI

struct StepNode: View {
    enum Kind { case move(Move), head(Run.Outcome?), ask }
    let kind: Kind
    let first: Bool, last: Bool
    private let size: CGFloat = 24

    var body: some View {
        VStack(spacing: 6) {
            mark
                .frame(width: size, height: size)
                .frame(maxWidth: .infinity)
                .background { line }
            VStack(spacing: 1) {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.ink)
                if !place.isEmpty {
                    Text(place).font(.system(size: 10)).foregroundStyle(Palette.softInk)
                }
            }
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, 4)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var mark: some View {
        switch kind {
        case .move(let move): disc(move.symbol)
        case .head(nil): TurningPetal()
        case .ask: disc("questionmark")
        case .head(.done): disc("checkmark", filled: Palette.ink)
        case .head(.stopped): disc("stop.fill")
        case .head(.failed): disc("exclamationmark", filled: Palette.alarm)
        }
    }

    /// Grey for a step along the way, filled for the end.
    private func disc(_ symbol: String, filled: Color? = nil) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(filled == nil ? Palette.ink : .white)
            .frame(width: size, height: size)
            .inset(in: Circle(), tint: filled ?? Palette.well)
    }

    /// Stops short of the mark, whose disc can be seen through.
    private var line: some View {
        HStack(spacing: size + 8) {
            stroke.opacity(first ? 0 : 1)
            stroke.opacity(last ? 0 : 1)
        }
    }

    private var stroke: some View { Rectangle().fill(Palette.thread).frame(height: 1) }

    private var title: String {
        switch kind {
        case .move(let move): move.count > 1 ? "\(move.label) ×\(move.count)" : move.label
        case .head(nil): "Looking"
        case .ask: "Asking"
        case .head(.done): "Done"
        case .head(.stopped): "Stopped"
        case .head(.failed): "Not done"
        }
    }

    private var place: String {
        if case .move(let move) = kind { return move.place }
        return ""
    }
}
