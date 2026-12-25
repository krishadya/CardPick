//
//  ExploreView.swift
//  CardPick
//
//  The searchable card catalog. Users browse cards, open details and add them to the wallet.
//

import SwiftData
import SwiftUI

struct ExploreView: View {
    private enum Filter: String, CaseIterable, Identifiable {
        case all = "All"
        case noAnnualFee = "No annual fee"
        case cashBack = "Cash back"
        case points = "Points"

        var id: String { rawValue }

        func matches(_ card: CardProduct) -> Bool {
            switch self {
            case .all: return true
            case .noAnnualFee: return card.annualFee == 0
            case .cashBack: return card.program.kind == .cashBack
            case .points: return card.program.kind == .points
            }
        }
    }

    @Environment(CatalogStore.self) private var catalog
    @Environment(\.modelContext) private var modelContext
    @Query private var ownedCards: [OwnedCard]
    @State private var searchText = ""
    @State private var filter: Filter = .all
    @Namespace private var cardZoom

    private var filteredCards: [CardProduct] {
        let query = MerchantSearch.normalize(searchText)
        return catalog.cards.filter { card in
            filter.matches(card) && (query.isEmpty || MerchantSearch.normalize(card.fullName).contains(query))
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    SearchField(text: $searchText, prompt: "Search \(catalog.cards.count) cards")
                        .accessibilityIdentifier("explore-search")

                    filterChips

                    if filteredCards.isEmpty {
                        EmptyStateView(systemImage: "magnifyingglass",
                                       title: "No matching cards",
                                       message: "This version of CardPick includes \(catalog.cards.count) popular US cards.",
                                       actionTitle: "Clear search") {
                            searchText = ""
                            filter = .all
                        }
                    } else {
                        LazyVStack(spacing: Spacing.s) {
                            ForEach(filteredCards) { card in
                                row(for: card)
                                    .transition(.opacity)
                            }
                        }
                        .animation(Motion.gentle, value: filteredCards.map(\.id))
                    }

                    if catalog.dataStatus == .prototype {
                        Text("Catalog contains prototype data that has not been verified yet.")
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.top, Spacing.s)
                    }
                }
                .screenMargins()
                .padding(.bottom, Spacing.xxl)
            }
            .scrollDismissesKeyboard(.immediately)
            .readableContentWidth()
            .screenBackground()
            .navigationTitle("Explore")
            .adaptiveTitleDisplayMode()
            .navigationDestination(for: CardRoute.self) { route in
                CardDetailView(cardID: route.cardID)
                    .zoomDestination(id: route.cardID, in: cardZoom)
            }
        }
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.s) {
                ForEach(Filter.allCases) { option in
                    Button {
                        withAnimation(Motion.gentle) { filter = option }
                    } label: {
                        ChipLabel(title: option.rawValue, isSelected: filter == option)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                    .accessibilityAddTraits(filter == option ? .isSelected : [])
                }
            }
        }
        // The outer screen already adds side margins on wide screens.
        .contentMargins(.horizontal, 0, for: .scrollContent)
        // Chips slide to the screen edge instead of being cut off at the margin.
        .scrollClipDisabled()
        // The taller tap targets shouldn't push the rows apart.
        .padding(.vertical, -Spacing.xs)
        .sensoryFeedback(.selection, trigger: filter)
    }

    private func row(for card: CardProduct) -> some View {
        let isOwned = ownedCards.contains { $0.cardID == card.id }
        return HStack(spacing: Spacing.s) {
            NavigationLink(value: CardRoute(cardID: card.id)) {
                CardRow(card: card, subtitle: card.summaryText)
                    .zoomSource(id: card.id, in: cardZoom)
            }
            .buttonStyle(.pressable)

            Button {
                withAnimation {
                    if isOwned {
                        WalletActions.remove(card.id, existing: ownedCards, in: modelContext)
                    } else {
                        WalletActions.add(card.id, existing: ownedCards, in: modelContext)
                    }
                }
            } label: {
                Image(systemName: isOwned ? "checkmark" : "plus")
                    .font(.body.weight(.bold))
                    .contentTransition(.symbolEffect(.replace))
                    .foregroundStyle(isOwned ? Theme.onAccent : Theme.accent)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(isOwned ? Theme.accent : Theme.surface))
                    .overlay(Circle().strokeBorder(isOwned ? Color.clear : Theme.border, lineWidth: 1))
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(isOwned ? "Remove \(card.name) from wallet" : "Add \(card.name) to wallet")
            .accessibilityIdentifier("explore-toggle-\(card.id)")
            .sensoryFeedback(.impact(weight: .light), trigger: isOwned)
        }
    }
}
