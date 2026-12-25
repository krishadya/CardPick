//
//  BestCardEntry.swift
//  CardPickWidgets
//
//  What a widget shows at a moment in time, and when it should change.
//

import AppIntents
import WidgetKit

/// The best card for one or more categories on a given day.
struct BestCardEntry: TimelineEntry {
    struct Pick: Identifiable {
        let category: SpendCategory
        /// Nil when the wallet is empty.
        let best: Recommendation?
        var id: String { category.id }
    }

    let date: Date
    let picks: [Pick]

    init(date: Date, categories: [SpendCategory], quickPick: QuickPick) {
        self.date = date
        picks = categories.map { Pick(category: $0, best: quickPick.result(for: $0, date: date).best) }
    }

    /// A made-up wallet for the widget gallery, where the user may not have added cards yet.
    static func sample(_ categories: [SpendCategory]) -> BestCardEntry {
        let cards = ["capital-one-savor", "bofa-customized-cash", "wells-fargo-active-cash"]
        let wallet = WalletSnapshot(cards: cards.map { .init(cardID: $0, settings: .standard) })
        return BestCardEntry(date: .now, categories: categories, quickPick: QuickPick(snapshot: wallet))
    }

    /// Today's picks plus one entry per day for the next week, because quarterly
    /// categories and limited-time offers start and end at midnight. The app also
    /// refreshes the widgets whenever the wallet changes.
    static func timeline(for categories: [SpendCategory], now: Date = .now) -> Timeline<BestCardEntry> {
        let quickPick = QuickPick()
        let calendar = Calendar.current
        let midnights = (1...7).compactMap {
            calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: now))
        }
        let entries = ([now] + midnights).map {
            BestCardEntry(date: $0, categories: categories, quickPick: quickPick)
        }
        return Timeline(entries: entries, policy: .atEnd)
    }
}

// MARK: - One category, chosen by the user

struct ChooseCategoryIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Choose a Category"
    static let description = IntentDescription("Shows your best card for a category.")

    @Parameter(title: "Category", default: .dining)
    var category: SpendCategory
}

struct CategoryProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> BestCardEntry {
        .sample([.dining])
    }

    func snapshot(for configuration: ChooseCategoryIntent, in context: Context) async -> BestCardEntry {
        let quickPick = QuickPick()
        if context.isPreview && quickPick.wallet.isEmpty { return .sample([configuration.category]) }
        return BestCardEntry(date: .now, categories: [configuration.category], quickPick: quickPick)
    }

    func timeline(for configuration: ChooseCategoryIntent, in context: Context) async -> Timeline<BestCardEntry> {
        BestCardEntry.timeline(for: [configuration.category])
    }

    /// Ready-made choices, used by the Lock Screen gallery.
    func recommendations() -> [AppIntentRecommendation<ChooseCategoryIntent>] { [] }
}

// MARK: - Dining, groceries and gas together

struct EverydayProvider: TimelineProvider {
    static let categories: [SpendCategory] = [.dining, .groceries, .gas]

    func placeholder(in context: Context) -> BestCardEntry {
        .sample(Self.categories)
    }

    func getSnapshot(in context: Context, completion: @escaping (BestCardEntry) -> Void) {
        let quickPick = QuickPick()
        if context.isPreview && quickPick.wallet.isEmpty {
            completion(.sample(Self.categories))
        } else {
            completion(BestCardEntry(date: .now, categories: Self.categories, quickPick: quickPick))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BestCardEntry>) -> Void) {
        completion(BestCardEntry.timeline(for: Self.categories))
    }
}
