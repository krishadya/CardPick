//
//  BestCardView.swift
//  CardPick
//
//  The answer: the winning card, what it earns and why. The card lights up the
//  panel in its own colors, and flips over when another card takes the lead.
//

import SwiftUI

struct BestCardView: View {
    let recommendation: Recommendation
    var tiedWith: [Recommendation] = []
    /// "Earns ≈ $1.20 more than Active Cash".
    var comparison: String?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var rateSize = 46

    private var card: CardProduct { recommendation.card }
    private var isLargeText: Bool { dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            heading
            art
            value
            Divider().overlay(Theme.border)
            explanation
        }
        .padding(Spacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { panel }
        .accessibilityElement(children: .combine)
        // The light and shine reach past the panel; VoiceOver should outline only the panel.
        .contentShape(.accessibility, Rectangle())
        .accessibilityIdentifier("best-card")
    }

    // MARK: - Parts

    private var heading: some View {
        // Side by side normally; stacked at accessibility text sizes.
        let layout = isLargeText
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
            : AnyLayout(HStackLayout())
        return layout {
            Text(tiedWith.isEmpty ? "BEST CARD" : "BEST CARD · TIE")
                .font(.caption.weight(.heavy))
                .tracking(1.2)
                .foregroundStyle(Theme.accent)
            if !isLargeText { Spacer() }
            RateKindBadge(recommendation: recommendation)
        }
    }

    private var art: some View {
        ZStack {
            CardArtView(name: card.name, network: card.network, style: card.art)
                .cardShine()
                .id(card.id)
                .transition(CardFlipTransition())
        }
        .frame(maxWidth: 290)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    private var value: some View {
        let layout = isLargeText
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
            : AnyLayout(HStackLayout(alignment: .center, spacing: Spacing.m))
        return layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(card.name)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text(RecommendationText.detail(recommendation))
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(RecommendationText.headline(recommendation))
                .font(.system(size: rateSize, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                // Digits roll up or down when the amount changes.
                .contentTransition(.numericText(value: recommendation.rankingValue))
                // The number is the answer, so it gets its space before the name does.
                .layoutPriority(1)
        }
    }

    private var explanation: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Label {
                Text(recommendation.reason)
                    .foregroundStyle(Theme.textPrimary)
            } icon: {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(Theme.accent)
            }
            .font(.subheadline.weight(.medium))

            if let comparison {
                note(comparison, systemImage: "arrow.up.right")
            }
            if !tiedWith.isEmpty {
                note("Earns the same as \(tiedWith.map(\.card.name).formatted(.list(type: .and))). Any of them is a good choice.",
                     systemImage: "equal")
            }
            ForEach(recommendation.warnings) { warning in
                WarningLabel(text: warning.message)
            }
            ForEach(recommendation.tips) { tip in
                note(tip.message, systemImage: "lightbulb")
            }
        }
        .labelStyle(.aligned)
    }

    private func note(_ text: String, systemImage: String) -> some View {
        Label(text, systemImage: systemImage)
            .font(.footnote.weight(.medium))
            .foregroundStyle(Theme.textSecondary)
    }

    private var panel: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
        return shape
            .fill(LinearGradient(colors: [Theme.surfaceHighlight, Theme.forest],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(alignment: .top) {
                CardGlow(style: card.art, strength: 0.75)
                    .frame(height: 400)
                    .offset(y: -50)
                    .id(card.id)
                    .transition(.opacity)
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(Theme.accent, lineWidth: 1.5))
    }
}

/// A banner explaining that some cards can't be used at this merchant.
struct NetworkBanner: View {
    let message: String
    let excludedCount: Int

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.m) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.warning)
            VStack(alignment: .leading, spacing: 2) {
                Text(message)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(excludedCount == 1 ? "1 of your cards can't be used here." : "\(excludedCount) of your cards can't be used here.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.warning.opacity(0.1)))
        .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.warning.opacity(0.6), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// A small badge saying whether a rate is the card's everyday base rate,
/// a bonus with no conditions, or a bonus that depends on a condition.
struct RateKindBadge: View {
    let recommendation: Recommendation

    private var title: String {
        if recommendation.isBaseRate { return "Base rate" }
        return recommendation.isConditional ? "Conditional bonus" : "Bonus rate"
    }

    var body: some View {
        Text(title)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(recommendation.isConditional ? Theme.warning : Theme.textSecondary)
            .fixedSize()
            .padding(.horizontal, Spacing.s)
            .padding(.vertical, 3)
            .background(Capsule().strokeBorder(recommendation.isConditional ? Theme.warning.opacity(0.6) : Theme.border))
            .accessibilityLabel(title)
    }
}
