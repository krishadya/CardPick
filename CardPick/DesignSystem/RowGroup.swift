//
//  RowGroup.swift
//  CardPick
//
//  Rows that belong together, shown in one rounded surface with thin lines
//  between them instead of a separate box around every row.
//

import SwiftUI

struct RowGroup<Data: RandomAccessCollection, Row: View>: View where Data.Element: Identifiable {
    private let data: Data
    private let row: (Data.Element) -> Row

    init(_ data: Data, @ViewBuilder row: @escaping (Data.Element) -> Row) {
        self.data = data
        self.row = row
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(data) { item in
                row(item)
                    .overlay(alignment: .top) {
                        if item.id != data.first?.id {
                            Rectangle()
                                .fill(Theme.graphiteBorder)
                                .frame(height: 1)
                                .padding(.leading, Spacing.l)
                        }
                    }
            }
        }
        .groupSurface()
    }
}

/// Highlights a row inside a `RowGroup` while it is pressed.
struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(configuration.isPressed ? Theme.surfaceRaised : .clear)
            .contentShape(Rectangle())
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == RowButtonStyle {
    static var row: RowButtonStyle { RowButtonStyle() }
}

extension View {
    /// The rounded graphite surface behind grouped rows. The border turns lime when highlighted.
    func groupSurface(isHighlighted: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
        return background(Theme.surface)
            .clipShape(shape)
            .overlay(shape.strokeBorder(isHighlighted ? Theme.accent : Theme.graphiteBorder,
                                        lineWidth: isHighlighted ? 1.5 : 1))
    }
}

/// The small arrow at the end of a row that opens another screen.
struct RowChevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.textSecondary)
            .accessibilityHidden(true)
    }
}
