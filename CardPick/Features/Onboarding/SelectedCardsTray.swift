//
//  SelectedCardsTray.swift
//  CardPick
//
//  Small overlapping pictures of the cards chosen so far, above the Continue button.
//

import SwiftUI

struct SelectedCardsTray: View {
    let cards: [CardProduct]

    private let limit = 7
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // The newest cards stay visible; older ones are counted.
        let shown = Array(cards.suffix(limit))
        let hiddenCount = cards.count - shown.count

        HStack(spacing: -20) {
            if hiddenCount > 0 {
                Text("+\(hiddenCount)")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.textSecondary)
                    .contentTransition(.numericText())
                    .padding(.trailing, 28)
            }
            ForEach(shown) { card in
                CardArtView(name: card.name, network: card.network, style: card.art, showsShadow: false)
                    .frame(width: 52)
                    // A dark edge keeps overlapping cards apart.
                    .padding(2)
                    .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Theme.background))
                    .transition(reduceMotion ? .opacity : .offset(y: -28).combined(with: .scale(scale: 0.7)).combined(with: .opacity))
            }
        }
        .frame(height: 38)
        .animation(Motion.gentle, value: cards.map(\.id))
        // The Continue button already says how many cards are selected.
        .accessibilityHidden(true)
    }
}
