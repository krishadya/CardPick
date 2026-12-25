//
//  ResultsView.swift
//  CardPick
//
//  Shows the best card for a purchase, why it wins, and how the other cards compare.
//  The user can switch between in store and online, enter an amount, or correct
//  the category, and the ranking updates instantly.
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
            VStack(alignment: .leading, spacing: Spacing.xl) {
                header
                    .entrance()
                purchaseControls
                    .entrance(1)

                if wallet.isEmpty {
                    EmptyStateView(systemImage: "wallet.pass",
                                   title: "No cards to compare",
                                   message: "Add the cards you own to see which one wins here.",
                                   actionTitle: "Add cards") {
                        router.selectedTab = .explore
                    }
                } else {
                    if let firstExclusion = result.excluded.first {
                        NetworkBanner(message: firstExclusion.reason, excludedCount: result.excluded.count)
                    }

                    if let best = result.best {
                        BestCardView(recommendation: best,
                                     tiedWith: result.tiedWithBest,
                                     comparison: RecommendationText.comparison(result))
                            .id(best.card.id)
                            .transition(.opacity.combined(with: .scale(scale: 0.94)))
                            .entrance(2)
                    } else {
                        EmptyStateView(systemImage: "creditcard.trianglebadge.exclamationmark",
                                       title: "None of your cards work here",
                                       message: "Based on the merchant's accepted card networks.")
                    }

                    if !result.others.isEmpty {
                        otherCards(result.others)
                            .entrance(5)
                    }
                    if !result.excluded.isEmpty {
                        excludedCards(result.excluded)
                            .entrance(7)
                    }
                }

                footer
            }
            .padding(.horizontal, Spacing.screen)
            .padding(.bottom, Spacing.xxl)
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: result)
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
        .task { recordSearch() }
        .onChange(of: category) { updateHistory() }
        .onChange(of: channel) { updateHistory() }
        .onChange(of: amountText) { updateHistory() }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack(spacing: Spacing.s) {
                Button {
                    isChoosingCategory = true
                } label: {
                    // When the title is already the category, the chip just offers to change it.
                    ChipLabel(title: isCategoryOnly ? "Change category" : category.displayName,
                              systemImage: "pencil", isSelected: true)
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Category: \(category.displayName)")
                .accessibilityHint("Change the category")
                .accessibilityIdentifier("category-chip")

                if merchant?.onlineOnly == true {
                    ChipLabel(title: "Online only", systemImage: "globe")
                }
            }

            if let merchant, category == merchant.category, let note = merchant.note {
                Label(note, systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    private var purchaseControls: some View {
        VStack(spacing: Spacing.m) {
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
                    Text("Amount")
                        .foregroundStyle(Theme.textSecondary)
                    if !dynamicTypeSize.isAccessibilitySize {
                        Spacer()
                    }
                    HStack(spacing: 2) {
                        Text("$")
                            .foregroundStyle(amountText.isEmpty ? Theme.textSecondary : Theme.textPrimary)
                        TextField("", text: $amountText, prompt: Text("Optional").foregroundStyle(Theme.textSecondary))
                            .keyboardType(.decimalPad)
                            .fixedSize()
                            .focused($isAmountFocused)
                            .accessibilityLabel("Purchase amount in dollars, optional")
                            .accessibilityIdentifier("amount-field")
                    }
                    .font(.title3.weight(.semibold))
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
                .strokeBorder(isAmountFocused ? Theme.accent : Theme.border, lineWidth: 1))
            .onTapGesture { isAmountFocused = true }
        }
    }

    private func otherCards(_ others: [Recommendation]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Your other cards")
            ForEach(Array(others.enumerated()), id: \.element.id) { index, recommendation in
                NavigationLink(value: CardRoute(cardID: recommendation.card.id)) {
                    CardRow(card: recommendation.card, subtitle: RecommendationText.rateLine(recommendation)) {
                        Text("#\(index + 2)")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .buttonStyle(.pressable)
            }
        }
    }

    private func excludedCards(_ excluded: [ExcludedCard]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(title: "Can't use here")
            ForEach(excluded) { item in
                CardRow(card: item.card, subtitle: "\(item.card.network.displayName) not accepted \(channel == .inStore ? "in store" : "online")") {
                    Image(systemName: "nosign")
                        .foregroundStyle(Theme.textSecondary)
                }
                .opacity(0.55)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(item.card.name). \(item.reason)")
            }
        }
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

// MARK: - Best card

struct BestCardView: View {
    let recommendation: Recommendation
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var tiedWith: [Recommendation] = []
    /// "Earns ≈ $1.20 more than Active Cash".
    var comparison: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            let isLarge = dynamicTypeSize.isAccessibilitySize
            let headerLayout = isLarge
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
                : AnyLayout(HStackLayout())
            headerLayout {
                Text(tiedWith.isEmpty ? "BEST CARD" : "BEST CARD · TIE")
                    .font(.caption.weight(.heavy))
                    .tracking(1.2)
                    .foregroundStyle(Theme.accent)
                if !isLarge {
                    Spacer()
                }
                RateKindBadge(recommendation: recommendation)
            }

            let bodyLayout = isLarge
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.l))
                : AnyLayout(HStackLayout(alignment: .center, spacing: Spacing.l))
            bodyLayout {
                CardArtView(name: recommendation.card.name,
                            network: recommendation.card.network,
                            style: recommendation.card.art)
                    .cardShine()
                    .frame(width: 132)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(recommendation.card.name)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(RecommendationText.headline(recommendation))
                        .font(.title.weight(.heavy))
                        .foregroundStyle(Theme.accent)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        // Digits roll when the amount changes.
                        .contentTransition(.numericText())
                    Text(RecommendationText.detail(recommendation))
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            Divider().overlay(Theme.border)

            Label {
                Text(recommendation.reason)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(Theme.accent)
            }
            .font(.subheadline.weight(.medium))

            if let comparison {
                Label(comparison, systemImage: "arrow.up.right.circle")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
            }

            if !tiedWith.isEmpty {
                Label("Earns the same as \(tiedWith.map(\.card.name).formatted(.list(type: .and))). Any of them is a good choice.",
                      systemImage: "equal.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ForEach(recommendation.warnings) { warning in
                WarningLabel(text: warning.message)
            }

            ForEach(recommendation.tips) { tip in
                Label(tip.message, systemImage: "lightbulb")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .surfaceCard(isHighlighted: true)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("best-card")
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

/// Short texts describing a recommendation's value.
enum RecommendationText {
    /// "Earns ≈ $1.20 more than Active Cash" or "Earns 1 percentage point more than Active Cash".
    static func comparison(_ result: RecommendationResult) -> String? {
        guard let advantage = result.advantage, let next = result.nextBest else { return nil }
        if result.best?.estimatedReward != nil {
            return "Earns ≈ \(RewardFormat.currency(advantage)) more than \(next.card.name)"
        }
        let points = advantage.formatted(.number.precision(.fractionLength(0...2)))
        return "Earns \(points) percentage point\(advantage == 1 ? "" : "s") more than \(next.card.name)"
    }

    /// "≈ $2.53" with an amount, otherwise "3%".
    static func headline(_ recommendation: Recommendation) -> String {
        if let reward = recommendation.estimatedReward {
            return "≈ \(RewardFormat.currency(reward))"
        }
        return RewardFormat.percent(recommendation.effectivePercent)
    }

    /// "3% cash back" or "3x points · worth ≈ 3%".
    static func detail(_ recommendation: Recommendation) -> String {
        let card = recommendation.card
        let label = card.rateLabel(forRate: recommendation.earnRate)
        if card.program.kind == .points {
            return "\(label) · worth ≈ \(RewardFormat.percent(recommendation.effectivePercent))"
        }
        return label
    }

    /// "2% · ≈ $1.68" for the comparison rows.
    static func rateLine(_ recommendation: Recommendation) -> String {
        var line = recommendation.card.program.kind == .points
            ? "\(recommendation.card.rateLabel(forRate: recommendation.earnRate)) (≈ \(RewardFormat.percent(recommendation.effectivePercent)))"
            : RewardFormat.percent(recommendation.effectivePercent)
        if let reward = recommendation.estimatedReward {
            line += " · ≈ \(RewardFormat.currency(reward))"
        }
        return line
    }
}
