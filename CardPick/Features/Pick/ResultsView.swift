//
//  ResultsView.swift
//  CardPick
//
//  Shows the best card for a purchase first, then the choices that can change it
//  (in store or online, an amount, the category) and how the other cards compare.
//  The ranking updates instantly.
//

import SwiftData
import SwiftUI

struct ResultsView: View {
    let query: PickQuery

    @Environment(CatalogStore.self) private var catalog
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \OwnedCard.addedAt) private var ownedCards: [OwnedCard]

    @State private var channel: PurchaseChannel
    @State private var category: SpendCategory
    @State private var amountText: String
    @State private var historyEntry: SearchHistoryEntry?
    @State private var isChoosingCategory = false
    @State private var hasLanded = false
    @FocusState private var isAmountFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let engine = RecommendationEngine()

    init(query: PickQuery) {
        self.query = query
        _channel = State(initialValue: query.channel)
        _category = State(initialValue: query.category)
        _amountText = State(initialValue: query.amount.map { String(format: "%.2f", $0) } ?? "")
    }

    // MARK: - Derived values

    private var merchant: Merchant? {
        query.merchantID.flatMap { catalog.merchant(id: $0) }
    }

    private var title: String {
        merchant?.name ?? query.customName ?? category.displayName
    }

    /// True when the user tapped a category tile rather than a merchant.
    private var isCategoryOnly: Bool {
        merchant == nil && query.customName == nil
    }

    private var amount: Double? {
        AmountParser.parse(amountText)
    }

    private var wallet: [WalletCard] {
        ownedCards.compactMap { owned in
            catalog.card(id: owned.cardID).map { WalletCard(product: $0, settings: owned.settings) }
        }
    }

    private var result: RecommendationResult {
        let context = PurchaseContext(merchant: merchant, category: category, channel: channel, amount: amount)
        return engine.recommend(for: context, wallet: wallet)
    }

    // MARK: - Body

    var body: some View {
        let result = self.result

        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                categoryChips
                    .entrance()

                if wallet.isEmpty {
                    EmptyStateView(systemImage: "wallet.pass",
                                   showsWallet: true,
                                   title: "No cards to compare",
                                   message: "Add the cards you own to see which one wins here.",
                                   actionTitle: "Add cards") {
                        router.selectedTab = .explore
                    }
                } else {
                    // The answer comes first; everything that can change it follows.
                    if let best = result.best {
                        BestCardView(recommendation: best,
                                     tiedWith: result.tiedWithBest,
                                     comparison: RecommendationText.comparison(result))
                            .entrance()
                    } else {
                        EmptyStateView(systemImage: "creditcard.trianglebadge.exclamationmark",
                                       title: "None of your cards work here",
                                       message: "Based on the merchant's accepted card networks.")
                    }

                    if let firstExclusion = result.excluded.first {
                        NetworkBanner(message: firstExclusion.reason, excludedCount: result.excluded.count)
                            .entrance(2)
                            .transition(.opacity)
                    }

                    purchaseControls
                        .entrance(3)

                    if !result.others.isEmpty {
                        otherCards(result.others)
                            .entrance(4)
                    }
                    if !result.excluded.isEmpty {
                        excludedCards(result.excluded)
                            .entrance(5)
                    }
                }

                footer
            }
            .screenMargins()
            .padding(.bottom, Spacing.xxl)
            .animation(Motion.gentle, value: result)
        }
        .scrollDismissesKeyboard(.interactively)
        .readableContentWidth()
        .screenBackground()
        .navigationTitle(title)
        .adaptiveTitleDisplayMode()
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isAmountFocused = false }
                    .fontWeight(.semibold)
            }
        }
        .sheet(isPresented: $isChoosingCategory) {
            CategoryPickerSheet(selection: $category, merchant: merchant)
        }
        .sensoryFeedback(.selection, trigger: channel)
        .sensoryFeedback(.impact(weight: .medium), trigger: result.best?.card.id)
        // A light tap as the answer arrives.
        .sensoryFeedback(.impact(weight: .light), trigger: hasLanded)
        .task {
            recordSearch()
            hasLanded = result.best != nil
        }
        .onChange(of: category) { updateHistory() }
        .onChange(of: channel) { updateHistory() }
        .onChange(of: amountText) { updateHistory() }
    }

    // MARK: - Sections

    private var categoryChips: some View {
        HStack(spacing: Spacing.s) {
            Button {
                isChoosingCategory = true
            } label: {
                // When the title is already the category, the chip just offers to change it.
                ChipLabel(title: isCategoryOnly ? "Change category" : category.displayName,
                          systemImage: isCategoryOnly ? "pencil" : category.symbolName,
                          trailingImage: isCategoryOnly ? nil : "chevron.down")
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityLabel("Category: \(category.displayName)")
            .accessibilityHint("Change the category")
            .accessibilityIdentifier("category-chip")

            if merchant?.onlineOnly == true {
                ChipLabel(title: "Online only", systemImage: "globe")
            }
        }
        .padding(.vertical, -Spacing.xs)
    }

    private var purchaseControls: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Your purchase")

            Picker("Purchase type", selection: $channel) {
                ForEach(PurchaseChannel.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .disabled(merchant?.onlineOnly == true)

            VStack(alignment: .leading, spacing: Spacing.xs) {
                // Side by side normally; stacked at accessibility text sizes.
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
                    : AnyLayout(HStackLayout(spacing: Spacing.s))
                layout {
                    HStack(spacing: Spacing.xs) {
                        Text("Amount")
                            .foregroundStyle(Theme.textPrimary)
                        Text("(optional)")
                            .foregroundStyle(Theme.textSecondary)
                    }
                    if !dynamicTypeSize.isAccessibilitySize {
                        Spacer()
                    }
                    HStack(spacing: 2) {
                        Text("$")
                            .foregroundStyle(amountText.isEmpty ? Theme.textSecondary : Theme.textPrimary)
                        TextField("", text: $amountText, prompt: Text("0.00").foregroundStyle(Theme.textSecondary))
                            .keyboardType(.decimalPad)
                            .fixedSize()
                            .focused($isAmountFocused)
                            .accessibilityLabel("Purchase amount in dollars, optional")
                            .accessibilityIdentifier("amount-field")
                    }
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(minHeight: 32)
                }
                if !amountText.isEmpty && amount == nil {
                    Text("Enter an amount between $0.01 and $999,999.")
                        .font(.footnote)
                        .foregroundStyle(Theme.warning)
                }
            }
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                .strokeBorder(isAmountFocused ? Theme.accent : Theme.graphiteBorder, lineWidth: isAmountFocused ? 1.5 : 1))
            .contentShape(Rectangle())
            .onTapGesture { isAmountFocused = true }
            .animation(Motion.quick, value: isAmountFocused)

            if let merchant, category == merchant.category, let note = merchant.note {
                Label(note, systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, Spacing.s)
    }

    private func otherCards(_ others: [Recommendation]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Your other cards")
            RowGroup(others) { recommendation in
                NavigationLink(value: CardRoute(cardID: recommendation.card.id)) {
                    CardRow(card: recommendation.card,
                            subtitle: RecommendationText.detail(recommendation),
                            hasSurface: false) {
                        Text(RecommendationText.headline(recommendation))
                            .font(.system(.title3, design: .rounded, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .contentTransition(.numericText(value: recommendation.rankingValue))
                    }
                }
                .buttonStyle(.row)
            }
        }
        .padding(.top, Spacing.s)
    }

    private func excludedCards(_ excluded: [ExcludedCard]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Can't use here")
            RowGroup(excluded) { item in
                CardRow(card: item.card,
                        subtitle: "\(item.card.network.displayName) not accepted \(channel == .inStore ? "in store" : "online")",
                        hasSurface: false) {
                    Image(systemName: "nosign")
                        .foregroundStyle(Theme.textSecondary)
                }
                .saturation(0.2)
                .opacity(0.65)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(item.card.name). \(item.reason)")
            }
        }
        .padding(.top, Spacing.s)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Estimates only. Actual rewards depend on each issuer's terms and how the merchant classifies the purchase.")
            if catalog.dataStatus == .prototype {
                Text("Using prototype card data that has not been verified yet.")
                    .foregroundStyle(Theme.warning)
            }
        }
        .font(.footnote)
        .foregroundStyle(Theme.textSecondary)
        .padding(.top, Spacing.s)
    }

    // MARK: - History

    private func recordSearch() {
        guard historyEntry == nil else { return }
        let bestCardID = result.best?.card.id

        let existing = query.historyEntryID.flatMap { modelContext.registeredModel(for: $0) as SearchHistoryEntry? }
            ?? HistoryStore.existingEntry(merchantID: merchant?.id, customName: query.customName,
                                          category: category, in: modelContext)
        if let existing {
            existing.createdAt = .now
            existing.category = category
            existing.channel = channel
            existing.amount = amount
            existing.bestCardID = bestCardID
            historyEntry = existing
        } else {
            let entry = SearchHistoryEntry(merchantID: merchant?.id,
                                           customMerchantName: query.customName,
                                           title: title,
                                           category: category,
                                           channel: channel,
                                           amount: amount,
                                           bestCardID: bestCardID)
            modelContext.insert(entry)
            historyEntry = entry
            HistoryStore.trim(modelContext)
        }
        HistoryStore.save(modelContext)
    }

    private func updateHistory() {
        guard let historyEntry else { return }
        historyEntry.category = category
        historyEntry.channel = channel
        historyEntry.amount = amount
        historyEntry.bestCardID = result.best?.card.id
        if isCategoryOnly {
            historyEntry.title = category.displayName
        }
        HistoryStore.save(modelContext)
    }
}
