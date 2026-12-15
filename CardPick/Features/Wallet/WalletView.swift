//
//  WalletView.swift
//  CardPick
//
//  The user's own cards, shown as card art. Tap a card for details.
//

import SwiftData
import SwiftUI

struct WalletView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \OwnedCard.addedAt) private var ownedCards: [OwnedCard]
    @State private var isEditingWallet = false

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
                    LazyVStack(alignment: .leading, spacing: Spacing.xl) {
                        Text(walletCards.count == 1 ? "1 card" : "\(walletCards.count) cards")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)

                        ForEach(walletCards) { card in
                            walletCard(card)
                        }
                    }
                    .padding(.horizontal, Spacing.screen)
                    .padding(.bottom, Spacing.xxl)
                }
            }
            .screenBackground()
            .navigationTitle("Wallet")
            .toolbar {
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
            }
            .sheet(isPresented: $isEditingWallet) {
                EditWalletSheet()
            }
        }
    }

    private func walletCard(_ card: CardProduct) -> some View {
        NavigationLink(value: CardRoute(cardID: card.id)) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                CardArtView(name: card.name, network: card.network, style: card.art)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(card.fullName)
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text(card.bestForText)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.leading)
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
        .contextMenu {
            Button(role: .destructive) {
                withAnimation {
                    WalletActions.remove(card.id, existing: ownedCards, in: modelContext)
                }
            } label: {
                Label("Remove from wallet", systemImage: "trash")
            }
        }
    }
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
