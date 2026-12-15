//
//  CardDetailView.swift
//  CardPick
//
//  Everything about one card: reward rules, fee, benefits, restrictions,
//  sources, and a button to add it to or remove it from the wallet.
//

import SwiftData
import SwiftUI

struct CardDetailView: View {
    let cardID: String

    @Environment(CatalogStore.self) private var catalog
    @Environment(\.modelContext) private var modelContext
    @Query private var ownedCards: [OwnedCard]

    private var isOwned: Bool {
        ownedCards.contains { $0.cardID == cardID }
    }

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
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: isOwned)
    }

    private func content(for card: CardProduct) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                CardArtView(name: card.name, network: card.network, style: card.art)
                    .padding(.horizontal, Spacing.l)
                    .padding(.top, Spacing.s)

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

                rewardsSection(card)

                if card.program.kind == .points, let note = card.program.valuationNote {
                    infoSection(title: "Points value", lines: [note])
                }
                if !card.benefits.isEmpty {
                    infoSection(title: "Benefits", lines: card.benefits)
                }
                if !card.restrictions.isEmpty {
                    infoSection(title: "Restrictions", lines: card.restrictions)
                }

                sourcesSection(card)
                walletButton
            }
            .padding(.horizontal, Spacing.screen)
            .padding(.bottom, Spacing.xxl)
        }
        .navigationTitle(card.name)
    }

    // MARK: - Sections

    private func rewardsSection(_ card: CardProduct) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Rewards")
            VStack(alignment: .leading, spacing: 0) {
                ForEach(card.rules) { rule in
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
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.accent)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, Spacing.s)
        .accessibilityElement(children: .combine)
    }

    private func notes(for rule: RewardRule, card: CardProduct) -> [String] {
        var notes: [String] = []
        if let channels = rule.channels, channels.count == 1, let channel = channels.first {
            notes.append("\(channel.displayName) purchases only")
        }
        if let cap = rule.cap {
            notes.append("Up to \(RewardFormat.wholeCurrency(cap.amount)) per \(cap.period.rawValue), then \(card.rateLabel(forRate: cap.rateAfterCap))")
        }
        if rule.requiresMembership == true, let membership = card.membership {
            notes.append("Requires \(membership)")
        }
        return notes
    }

    private func infoSection(title: String, lines: [String]) -> some View {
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
                    }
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
                Text(card.verifiedOn.map { "Verified on \($0)" } ?? "Not yet verified against official sources")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .surfaceCard(padding: Spacing.m)
        }
    }

    @ViewBuilder
    private var walletButton: some View {
        if isOwned {
            Button {
                withAnimation {
                    WalletActions.remove(cardID, existing: ownedCards, in: modelContext)
                }
            } label: {
                Label("Remove from wallet", systemImage: "minus.circle")
                    .foregroundStyle(Theme.danger)
            }
            .buttonStyle(.secondary)
        } else {
            Button {
                withAnimation {
                    WalletActions.add(cardID, existing: ownedCards, in: modelContext)
                }
            } label: {
                Label("Add to wallet", systemImage: "plus.circle")
            }
            .buttonStyle(.primary)
        }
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
