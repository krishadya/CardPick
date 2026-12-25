//
//  CardRow.swift
//  CardPick
//
//  A row with a small card thumbnail, the card name and a subtitle.
//  Used by card selection, Explore and results.
//

import SwiftUI

/// Navigation value for opening a card's detail screen.
struct CardRoute: Hashable {
    let cardID: String
}

struct CardRow<Trailing: View>: View {
    let card: CardProduct
    let subtitle: String
    /// False when the row sits in a `RowGroup`, which draws one surface for all rows.
    var hasSurface = true
    @ViewBuilder var trailing: Trailing

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: Spacing.m) {
            CardArtView(name: card.name, network: card.network, style: card.art, showsShadow: false)
                .frame(width: 60)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(card.name)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing
        }
        .padding(.horizontal, hasSurface ? Spacing.m : Spacing.l)
        .padding(.vertical, Spacing.m)
        .background {
            if hasSurface {
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .fill(Theme.surface)
                    .strokeBorder(Theme.graphiteBorder, lineWidth: 1)
            }
        }
    }
}

extension CardRow where Trailing == EmptyView {
    init(card: CardProduct, subtitle: String) {
        self.init(card: card, subtitle: subtitle) { EmptyView() }
    }
}

/// A round check mark that shows whether something is selected.
struct SelectionIndicator: View {
    let isSelected: Bool

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(isSelected ? Color.clear : Theme.border, lineWidth: 1.5)
                .background(Circle().fill(isSelected ? Theme.accent : Color.clear))
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.onAccent)
            }
        }
        .frame(width: 26, height: 26)
        .animation(Motion.quick, value: isSelected)
        .accessibilityHidden(true)
    }
}
