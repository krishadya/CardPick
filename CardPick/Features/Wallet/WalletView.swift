//
//  WalletView.swift
//  CardPick
//
//  The user's own cards, shown as full-size card art or as a compact list
//  (the choice is remembered). Tap a card for details and settings.
//

import SwiftData
import SwiftUI

struct WalletView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \OwnedCard.addedAt) private var ownedCards: [OwnedCard]
    @State private var isEditingWallet = false
    @Namespace private var cardZoom
    @AppStorage("walletLayout") private var layout: WalletLayout = .cards

    /// Owned cards that exist in the catalog. Unknown IDs are skipped quietly.
    private var walletCards: [CardProduct] {
        ownedCards.compactMap { catalog.card(id: $0.cardID) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if walletCards.isEmpty {
                    EmptyStateView(systemImage: "wallet.pass",
                                   title: "Your wallet is empty",
                                   message: "Add the cards you own to start getting recommendations.",
                                   actionTitle: "Add cards") {
                        isEditingWallet = true
                    }
                    .padding(.top, Spacing.xxl * 2)
                } else {
                    LazyVStack(alignment: .leading, spacing: layout == .cards ? Spacing.xl : Spacing.s) {
                        Text(walletCards.count == 1 ? "1 card" : "\(walletCards.count) cards")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .contentTransition(.numericText())

                        if layout == .cards {
                            // One column on iPhone; two side by side on wider screens like iPad.
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 280), spacing: Spacing.l, alignment: .top)],
                                      alignment: .leading, spacing: Spacing.xl) {
                                ForEach(walletCards) { card in
                                    walletCard(card)
                                        .scrollSettle()
                                }
                            }
                        } else {
                            ForEach(walletCards) { card in
                                compactRow(card)
                            }
                        }
                    }
                    .animation(.spring(response: 0.35, dampingFraction: 0.85), value: layout)
                    .padding(.horizontal, Spacing.screen)
                    .padding(.bottom, Spacing.xxl)
                }
            }
            .readableContentWidth()
            .screenBackground()
            .navigationTitle("Wallet")
            .adaptiveTitleDisplayMode()
            .sensoryFeedback(.selection, trigger: layout)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !walletCards.isEmpty {
                        Button {
                            layout = layout == .cards ? .list : .cards
                        } label: {
                            Image(systemName: layout == .cards ? "list.bullet" : "rectangle.stack")
                                .font(.body.weight(.semibold))
                                .contentTransition(.symbolEffect(.replace))
                        }
                        .accessibilityLabel(layout == .cards ? "Show as list" : "Show as cards")
                        .accessibilityIdentifier("wallet-layout-toggle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isEditingWallet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityLabel("Add or remove cards")
                }
            }
            .navigationDestination(for: CardRoute.self) { route in
                CardDetailView(cardID: route.cardID)
                    .zoomDestination(id: route.cardID, in: cardZoom)
            }
            .sheet(isPresented: $isEditingWallet) {
                EditWalletSheet()
            }
        }
    }

    private func compactRow(_ card: CardProduct) -> some View {
        NavigationLink(value: CardRoute(cardID: card.id)) {
            CardRow(card: card, subtitle: settingsSummary(card) ?? card.bestForText) {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
            }
            .zoomSource(id: card.id, in: cardZoom)
        }
        .buttonStyle(.pressable)
        .accessibilityHint("Shows card details")
        .contextMenu { removeButton(card) }
    }

    /// A short description of the card's current settings, if it has any.
    private func settingsSummary(_ card: CardProduct) -> String? {
        guard let owned = ownedCards.first(where: { $0.cardID == card.id }) else { return nil }
        if let choice = card.choice(id: owned.selectedCategoryRaw), card.choices?.isEmpty == false {
            return "3% choice: \(choice.title)"
        }
        if let rotating = card.rotating, let period = rotating.period(on: .now), rotating.requiresActivation {
            return owned.activatedPeriodIDs.contains(period.id)
                ? "\(period.title) activated"
                : "\(period.title) not activated. Tap to update"
        }
        if let membership = card.membership, membership.affectsRewards {
            return owned.hasMembership ? "With \(membership.name)" : "Without \(membership.name)"
        }
        return nil
    }

    private func removeButton(_ card: CardProduct) -> some View {
        Button(role: .destructive) {
            withAnimation {
                WalletActions.remove(card.id, existing: ownedCards, in: modelContext)
            }
        } label: {
            Label("Remove from wallet", systemImage: "trash")
        }
    }

    private func walletCard(_ card: CardProduct) -> some View {
        NavigationLink(value: CardRoute(cardID: card.id)) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                CardArtView(name: card.name, network: card.network, style: card.art)
                    .zoomSource(id: card.id, in: cardZoom)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(card.fullName)
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text(card.bestForText)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.leading)
                        if let summary = settingsSummary(card) {
                            Label(summary, systemImage: "slider.horizontal.3")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.horizontal, Spacing.xs)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows card details")
        .contextMenu { removeButton(card) }
    }
}

/// How the Wallet shows cards. Stored in @AppStorage so the choice is remembered.
enum WalletLayout: String {
    case cards
    case list
}

/// A sheet for choosing which catalog cards are in the wallet.
struct EditWalletSheet: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \OwnedCard.addedAt) private var ownedCards: [OwnedCard]
    @State private var selection: Set<String> = []

    var body: some View {
        NavigationStack {
            CardSelectionList(cards: catalog.cards, selection: $selection)
                .padding(.horizontal, Spacing.screen)
                .padding(.top, Spacing.s)
                .readableContentWidth()
                .screenBackground()
                .navigationTitle("Your cards")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                            .foregroundStyle(Theme.textSecondary)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            WalletActions.sync(selection: selection,
                                               catalogOrder: catalog.cards.map(\.id),
                                               existing: ownedCards,
                                               in: modelContext)
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }
                }
        }
        .onAppear {
            selection = Set(ownedCards.map(\.cardID))
        }
        .presentationDragIndicator(.visible)
    }
}
