//
//  PickView.swift
//  CardPick
//
//  The home screen: search a merchant, tap a category tile or repeat a recent
//  search. Each path reaches a recommendation in one tap.
//

import SwiftData
import SwiftUI

struct PickView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(AppRouter.self) private var router
    @Query private var ownedCards: [OwnedCard]
    @Query(sort: \SearchHistoryEntry.createdAt, order: .reverse) private var history: [SearchHistoryEntry]

    @State private var searchText = ""
    @State private var path = NavigationPath()
    @State private var isShowingSettings = false
    @FocusState private var isSearchFocused: Bool

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    SearchField(text: $searchText,
                                prompt: "Where are you shopping?",
                                isFocused: $isSearchFocused,
                                onSubmit: openFirstSuggestion)
                        .accessibilityIdentifier("merchant-search")

                    if !trimmedSearch.isEmpty {
                        suggestions
                    } else if ownedCards.isEmpty {
                        emptyWalletCard
                    } else {
                        categories
                        if !history.isEmpty {
                            recentSearches
                        }
                    }
                }
                .padding(.horizontal, Spacing.screen)
                .padding(.bottom, Spacing.xxl)
                .animation(.easeInOut(duration: 0.2), value: trimmedSearch.isEmpty)
            }
            .scrollDismissesKeyboard(.interactively)
            .screenBackground()
            .navigationTitle("Pick")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .navigationDestination(for: PickQuery.self) { query in
                ResultsView(query: query)
            }
            .navigationDestination(for: CardRoute.self) { route in
                CardDetailView(cardID: route.cardID)
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView()
            }
        }
    }

    // MARK: - Navigation

    private func open(_ query: PickQuery) {
        isSearchFocused = false
        searchText = ""
        path.append(query)
    }

    private func openFirstSuggestion() {
        if let first = catalog.searchMerchants(trimmedSearch).first {
            open(.merchant(first))
        }
    }

    // MARK: - Suggestions

    @ViewBuilder
    private var suggestions: some View {
        let matches = catalog.searchMerchants(trimmedSearch)

        if matches.isEmpty {
            unknownMerchant
        } else {
            VStack(alignment: .leading, spacing: Spacing.s) {
                SectionHeader(title: "Merchants")
                ForEach(matches) { merchant in
                    Button {
                        open(.merchant(merchant))
                    } label: {
                        MerchantRow(merchant: merchant)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityIdentifier("merchant-\(merchant.id)")
                }

                Text("Not listed? Keep typing, or pick a category below.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.top, Spacing.s)
                categoryList(customName: trimmedSearch)
            }
        }
    }

    private var unknownMerchant: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("We don't know \u{201C}\(trimmedSearch)\u{201D} yet")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("Choose the category that best fits this store to see your best card.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            .surfaceCard()

            SectionHeader(title: "Pick a category")
            categoryList(customName: trimmedSearch)
        }
    }

    /// A compact list of all categories, used as the fallback for unknown merchants.
    private func categoryList(customName: String) -> some View {
        VStack(spacing: Spacing.s) {
            ForEach(SpendCategory.allCases) { category in
                Button {
                    open(.category(category, customName: customName))
                } label: {
                    HStack(spacing: Spacing.m) {
                        Image(systemName: category.symbolName)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 24)
                            .accessibilityHidden(true)
                        Text(category.displayName)
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(.horizontal, Spacing.l)
                    .frame(minHeight: 48)
                    .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
                    .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.border, lineWidth: 1))
                }
                .buttonStyle(.pressable)
            }
        }
    }

    // MARK: - Home content

    private var categories: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Categories")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.m), count: 4), spacing: Spacing.m) {
                ForEach(SpendCategory.quickPicks) { category in
                    Button {
                        open(.category(category))
                    } label: {
                        CategoryTile(category: category)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityIdentifier("category-\(category.rawValue)")
                }
            }
        }
    }

    private var recentSearches: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Recent", actionTitle: "See all") {
                router.selectedTab = .history
            }
            ForEach(history.prefix(3)) { entry in
                Button {
                    open(.repeating(entry))
                } label: {
                    HistoryRow(entry: entry)
                }
                .buttonStyle(.pressable)
            }
        }
    }

    private var emptyWalletCard: some View {
        VStack(spacing: Spacing.l) {
            Image(systemName: "creditcard")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            VStack(spacing: Spacing.s) {
                Text("Add your cards first")
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text("CardPick compares only the cards you already own.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            Button("Add cards") {
                router.selectedTab = .explore
            }
            .buttonStyle(.primary)
            .frame(maxWidth: 220)
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
                .strokeBorder(Theme.border, style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
        )
    }
}

// MARK: - Rows and tiles

struct CategoryTile: View {
    let category: SpendCategory

    var body: some View {
        VStack(spacing: Spacing.s) {
            Image(systemName: category.symbolName)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(height: 24)
            Text(category.shortName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 78)
        .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.border, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(category.displayName)
        .accessibilityAddTraits(.isButton)
    }
}

struct MerchantRow: View {
    let merchant: Merchant

    var body: some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: merchant.category.symbolName)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Theme.background))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(merchant.name)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                HStack(spacing: Spacing.xs) {
                    Text(merchant.category.displayName)
                        .foregroundStyle(Theme.textSecondary)
                    if merchant.onlineOnly {
                        Text("· Online")
                            .foregroundStyle(Theme.textSecondary)
                    }
                    if merchant.categoryConfidence == .mayVary {
                        Text("· may vary")
                            .foregroundStyle(Theme.warning)
                    }
                }
                .font(.subheadline)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(Spacing.m)
        .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.border, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
