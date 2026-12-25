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
    @State private var isShowingMoreCategories = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var isSearchFocused: Bool

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    header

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
                        nearbyButton
                            .entrance()
                        categories
                        if !history.isEmpty {
                            recentSearches
                                .entrance(6)
                        }
                    }
                }
                .padding(.horizontal, Spacing.screen)
                .padding(.bottom, Spacing.xxl)
                .animation(.easeInOut(duration: 0.2), value: trimmedSearch.isEmpty)
            }
            .scrollDismissesKeyboard(.interactively)
            .readableContentWidth()
            .screenBackground()
            // The brand header replaces the navigation bar here; the title is still
            // used for the back button on pushed screens.
            .navigationTitle("Pick")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: PickQuery.self) { query in
                // A new identity per search, so switching searches never shows the old one.
                ResultsView(query: query)
                    .id(query)
            }
            .navigationDestination(for: NearbyRoute.self) { _ in
                NearbyView()
            }
            .navigationDestination(for: CardRoute.self) { route in
                CardDetailView(cardID: route.cardID)
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView()
            }
            .sheet(isPresented: $isShowingMoreCategories) {
                MoreCategoriesSheet { category in
                    isShowingMoreCategories = false
                    open(.category(category))
                }
            }
        }
        // On the stack itself, so it also runs while a pushed screen covers this one.
        .task(id: PendingLink(link: router.pendingLink, isActive: scenePhase == .active)) {
            await followPendingLink()
        }
    }

    private struct PendingLink: Equatable {
        let link: DeepLink?
        let isActive: Bool
    }

    /// Does what a tapped widget asked for. The tap arrives while the app is still
    /// opening, and SwiftUI ignores navigation and keyboard focus until the screen is
    /// ready, so this waits for the app to be active and then a moment longer.
    private func followPendingLink() async {
        guard scenePhase == .active, let link = router.pendingLink else { return }
        try? await Task.sleep(for: .milliseconds(250))
        guard !Task.isCancelled else { return }
        // Clearing the link restarts this task, so it is done last.
        defer { router.pendingLink = nil }
        isShowingSettings = false
        isShowingMoreCategories = false
        searchText = ""
        switch link {
        case .category(let category):
            isSearchFocused = false
            path = NavigationPath([PickQuery.category(category)])
        case .search:
            if !path.isEmpty {
                path = NavigationPath()
                // The field can take focus only after the pushed screen has slid away.
                try? await Task.sleep(for: .milliseconds(600))
            }
            isSearchFocused = true
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            BrandHeader()
            Spacer()
            Button {
                isShowingSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.surface))
                    .overlay(Circle().strokeBorder(Theme.graphiteBorder))
            }
            .buttonStyle(.pressable)
            .accessibilityLabel("Settings")
            .accessibilityIdentifier("settings-button")
        }
        .padding(.top, Spacing.s)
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
            .animation(Motion.quick, value: matches.map(\.id))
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
                        CategoryListLabel(category: category)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(.horizontal, Spacing.l)
                    .padding(.vertical, Spacing.s)
                    .frame(minHeight: 52)
                    .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
                    .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.graphiteBorder, lineWidth: 1))
                }
                .buttonStyle(.pressable)
                .accessibilityIdentifier("fallback-\(category.rawValue)")
            }
        }
    }

    // MARK: - Home content

    private var nearbyButton: some View {
        NavigationLink(value: NearbyRoute()) {
            HStack(spacing: Spacing.m) {
                Image(systemName: "location.fill")
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
                Text("Stores near me")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.l)
            .frame(minHeight: 48)
            .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.graphiteBorder, lineWidth: 1))
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier("nearby-button")
        // Sits close to the search field, because it is another way to find a store.
        .padding(.top, -Spacing.m)
    }

    private var categories: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Categories")
            // Four tiles per row normally; two at accessibility text sizes so names fit.
            let columnCount = dynamicTypeSize.isAccessibilitySize ? 2 : 4
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.m), count: columnCount), spacing: Spacing.m) {
                ForEach(Array(SpendCategory.quickPicks.enumerated()), id: \.element) { index, category in
                    Button {
                        open(.category(category))
                    } label: {
                        CategoryTile(category: category)
                    }
                    .buttonStyle(.pressable)
                    .entrance(index + 1)
                    .accessibilityIdentifier("category-\(category.rawValue)")
                }
                Button {
                    isShowingMoreCategories = true
                } label: {
                    CategoryTileLabel(symbolName: "ellipsis", title: "More", accessibilityLabel: "More categories")
                }
                .buttonStyle(.pressable)
                .entrance(SpendCategory.quickPicks.count + 1)
                .accessibilityIdentifier("category-more")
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
        CategoryTileLabel(symbolName: category.symbolName, title: category.shortName,
                          accessibilityLabel: category.displayName)
    }
}

/// The square tile used for categories and the "More" button.
struct CategoryTileLabel: View {
    let symbolName: String
    let title: String
    let accessibilityLabel: String

    var body: some View {
        VStack(spacing: Spacing.s) {
            Image(systemName: symbolName)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 24)
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 2)
        .padding(.vertical, Spacing.s)
        .frame(maxWidth: .infinity, minHeight: 78)
        .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.graphiteBorder, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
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
                    Text(merchant.subtitle)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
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
        .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.graphiteBorder, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

extension Merchant {
    /// "Coffee · Dining", or just "Dining" when the group adds nothing.
    var subtitle: String {
        // Skip the group when it only repeats the category ("Grocery" and "Groceries").
        guard let group,
              !category.displayName.lowercased().hasPrefix(String(group.lowercased().prefix(5))) else {
            return category.displayName
        }
        return "\(group) · \(category.displayName)"
    }
}

/// A category name with a one-line description, used in category lists.
struct CategoryListLabel: View {
    let category: SpendCategory

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(category.displayName)
                .foregroundStyle(Theme.textPrimary)
            Text(category.summary)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// The categories that don't fit on the Pick screen's grid.
struct MoreCategoriesSheet: View {
    let onSelect: (SpendCategory) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.s) {
                    ForEach(SpendCategory.moreCategories) { category in
                        Button {
                            onSelect(category)
                        } label: {
                            HStack(spacing: Spacing.m) {
                                Image(systemName: category.symbolName)
                                    .foregroundStyle(Theme.accent)
                                    .frame(width: 24)
                                    .accessibilityHidden(true)
                                CategoryListLabel(category: category)
                                Spacer()
                            }
                            .padding(.horizontal, Spacing.l)
                            .padding(.vertical, Spacing.s)
                            .frame(minHeight: 56)
                            .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
                            .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.graphiteBorder))
                        }
                        .buttonStyle(.pressable)
                        .accessibilityIdentifier("more-\(category.rawValue)")
                    }
                }
                .padding(.horizontal, Spacing.screen)
                .padding(.bottom, Spacing.xl)
            }
            .readableContentWidth()
            .screenBackground()
            .navigationTitle("More categories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
