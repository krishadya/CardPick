//
//  CardDetailView.swift
//  CardPick
//
//  Everything about one card: the user's settings for it (if owned), reward
//  rules, rotating categories, fees, intro offers, benefits, restrictions,
//  sources, and a button to add it to or remove it from the wallet.
//

import SwiftData
import SwiftUI

struct CardDetailView: View {
    let cardID: String

    @Environment(CatalogStore.self) private var catalog
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var ownedCards: [OwnedCard]

    private var owned: OwnedCard? {
        ownedCards.first { $0.cardID == cardID }
    }

    private var isOwned: Bool { owned != nil }

    var body: some View {
        Group {
            if let card = catalog.card(id: cardID) {
                content(for: card)
            } else {
                EmptyStateView(systemImage: "questionmark.circle",
                               title: "Card not found",
                               message: "This card is no longer in the CardPick catalog.")
                    .frame(maxHeight: .infinity)
            }
        }
        .readableContentWidth()
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: isOwned)
    }

    private func content(for card: CardProduct) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                CardArtView(name: card.name, network: card.network, style: card.art)
                    .cardShine()
                    .frame(maxWidth: 420)
                    .cardGlow(card.art, strength: 0.55)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, Spacing.l)
                    .padding(.vertical, Spacing.m)

                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(card.name)
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)
                    Text(card.detailSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                if card.dataStatus == .prototype {
                    PrototypeDataNotice()
                }

                if let owned, card.hasSettings {
                    VStack(alignment: .leading, spacing: Spacing.m) {
                        SectionHeader(title: "Your card settings")
                        CardSettingsView(card: card, owned: owned)
                            .surfaceCard(isHighlighted: false, padding: Spacing.l)
                    }
                }

                rewardsSection(card)

                if let rotating = card.rotating {
                    rotatingSection(rotating, card: card)
                }

                infoSection(title: "Fees and redemption", lines: feeLines(card))

                if !card.introOffers.isEmpty {
                    infoSection(title: "Intro offers",
                                lines: card.introOffers,
                                footnote: "Limited-time and new-cardmember offers. CardPick never includes them in recommendations.")
                }
                if !card.benefits.isEmpty {
                    infoSection(title: "Benefits", lines: card.benefits)
                }
                if !card.restrictions.isEmpty {
                    infoSection(title: "Restrictions", lines: card.restrictions)
                }

                sourcesSection(card)
                if isOwned { removeButton }
            }
            .screenMargins()
            .padding(.bottom, Spacing.xxl)
        }
        // Adding is the main thing to do here, so it stays in reach while reading.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !isOwned {
                addButton
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(Motion.gentle, value: isOwned)
        .navigationTitle(card.name)
    }

    // MARK: - Sections

    private func rewardsSection(_ card: CardProduct) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Rewards")
            VStack(alignment: .leading, spacing: 0) {
                ForEach(visibleRules(card)) { rule in
                    rewardLine(title: rule.title,
                               rate: card.shortRateLabel(forRate: rule.rate),
                               notes: notes(for: rule, card: card))
                    Divider().overlay(Theme.border)
                }
                rewardLine(title: card.baseRateDescription,
                           rate: card.shortRateLabel(forRate: card.baseRate),
                           notes: [])
            }
            .surfaceCard(padding: Spacing.m)
        }
    }

    private func rewardLine(title: String, rate: String, notes: [String]) -> some View {
        HStack(alignment: .top, spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                ForEach(notes, id: \.self) { note in
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(Theme.warning)
                }
            }
            Spacer(minLength: Spacing.s)
            Text(rate)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(Theme.accent)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, Spacing.s)
        .accessibilityElement(children: .combine)
    }

    /// For cards with a chosen category, shows only the rule for the user's choice
    /// (or the default choice when the card isn't in the wallet).
    private func visibleRules(_ card: CardProduct) -> [RewardRule] {
        let choiceID = owned?.selectedCategoryRaw ?? card.defaultChoiceID
        return card.rules.filter { $0.choiceID == nil || $0.choiceID == choiceID }
    }

    private func notes(for rule: RewardRule, card: CardProduct) -> [String] {
        var notes: [String] = []
        if let channels = rule.channels, channels.count == 1, let channel = channels.first {
            notes.append("\(channel.displayName) purchases only")
        }
        if let cap = rule.cap {
            var text = "Up to \(RewardFormat.wholeCurrency(cap.amount)) per \(cap.period.displayName)"
            if let shared = cap.sharedWith { text += " (\(shared))" }
            notes.append(text + ", then \(card.rateLabel(forRate: cap.rateAfterCap))")
        }
        if rule.requiresMembership == true, let membership = card.membership {
            if let fallback = rule.rateWithoutMembership {
                notes.append("Requires \(membership.name); \(card.shortRateLabel(forRate: fallback)) without it")
            } else {
                notes.append("Requires \(membership.name)")
            }
        }
        if rule.choiceID != nil {
            notes.append(isOwned ? "Your chosen category" : "Default choice category; you can pick another")
        }
        if let validUntil = rule.validUntil {
            notes.append("Limited-time offer through \(CatalogDate.display(validUntil))")
        }
        if let condition = rule.conditionNote {
            notes.append(condition)
        }
        return notes
    }

    private func rotatingSection(_ rotating: RotatingProgram, card: CardProduct) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Rotating \(card.shortRateLabel(forRate: rotating.rate)) categories")
            VStack(alignment: .leading, spacing: Spacing.m) {
                ForEach(rotating.periods) { period in
                    let isCurrent = rotating.period(on: .now)?.id == period.id
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        HStack {
                            Text(period.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            if isCurrent {
                                Text("NOW")
                                    .font(.caption2.weight(.heavy))
                                    .foregroundStyle(Theme.onAccent)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Theme.accent))
                            }
                        }
                        Text(period.categoryTitle)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary)
                        if let note = period.note {
                            Text(note)
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                Text("Up to \(RewardFormat.wholeCurrency(rotating.cap.amount)) in purchases per quarter, then \(card.rateLabel(forRate: rotating.cap.rateAfterCap)). \(rotating.requiresActivation ? "Activation required each quarter. " : "")\(rotating.upcomingNote ?? "")")
                    .font(.footnote)
                    .foregroundStyle(Theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .surfaceCard(padding: Spacing.m)
        }
    }

    private func feeLines(_ card: CardProduct) -> [String] {
        var lines = [card.annualFeeText]
        if let note = card.annualFeeNote { lines.append(note) }
        if let fee = card.foreignTransactionFee {
            lines.append(fee == "None" ? "No foreign transaction fees" : "Foreign transaction fee: \(fee)")
        }
        lines.append("Rewards: \(card.program.name)")
        if let note = card.program.valuationNote { lines.append(note) }
        return lines
    }

    private func infoSection(title: String, lines: [String], footnote: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: title)
            VStack(alignment: .leading, spacing: Spacing.s) {
                ForEach(lines, id: \.self) { line in
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                        Circle()
                            .fill(Theme.accent)
                            .frame(width: 5, height: 5)
                            .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 2 }
                        Text(line)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if let footnote {
                    Text(footnote)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .surfaceCard(padding: Spacing.m)
        }
    }

    private func sourcesSection(_ card: CardProduct) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Sources")
            VStack(alignment: .leading, spacing: Spacing.s) {
                ForEach(card.sources, id: \.url) { source in
                    Link(destination: source.url) {
                        HStack {
                            Text(source.title)
                                .font(.subheadline.weight(.semibold))
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.footnote.weight(.semibold))
                        }
                        .foregroundStyle(Theme.accent)
                    }
                }
                Text(card.verifiedOn.map { "Checked against these official pages on \(CatalogDate.display($0))" } ?? "Not yet verified against official sources")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .surfaceCard(padding: Spacing.m)
        }
    }

    private var addButton: some View {
        Button {
            WalletActions.add(cardID, existing: ownedCards, in: modelContext)
        } label: {
            Label("Add to wallet", systemImage: "plus")
        }
        .buttonStyle(.primary)
        .screenMargins()
        // As wide as the content above it.
        .frame(maxWidth: Layout.readableWidth)
        .padding(.top, Spacing.xl)
        .padding(.bottom, Spacing.m)
        .frame(maxWidth: .infinity)
        .background {
            // The page fades out behind the button.
            LinearGradient(colors: [Theme.background.opacity(0), Theme.background], startPoint: .top,
                           endPoint: UnitPoint(x: 0.5, y: 0.45))
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }

    private var removeButton: some View {
        Button {
            WalletActions.remove(cardID, existing: ownedCards, in: modelContext)
        } label: {
            Label("Remove from wallet", systemImage: "minus.circle")
                .foregroundStyle(Theme.danger)
        }
        .buttonStyle(.secondary)
    }
}

/// Explains that the shown reward data is a placeholder.
struct PrototypeDataNotice: View {
    var body: some View {
        Label {
            Text("Prototype data. These values are placeholders and have not been verified against the issuer's terms yet.")
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "hammer")
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(Theme.warning)
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                .fill(Theme.warning.opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                .strokeBorder(Theme.warning.opacity(0.5), lineWidth: 1)
        )
    }
}
