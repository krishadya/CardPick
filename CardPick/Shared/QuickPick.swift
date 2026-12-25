//
//  QuickPick.swift
//  CardPick
//
//  Answers "which card should I use?" without the app's screens. Siri and the
//  widgets use it; it runs the same RecommendationEngine as the app.
//

import Foundation

struct QuickPick {
    /// Loaded once, because reading the JSON files for every question would be wasteful.
    static let bundledCatalog = CatalogStore()

    var catalog: CatalogStore = QuickPick.bundledCatalog
    var snapshot: WalletSnapshot = .load()

    /// The user's cards, skipping any that are no longer in the catalog.
    var wallet: [WalletCard] {
        snapshot.cards.compactMap { saved in
            catalog.card(id: saved.cardID).map { WalletCard(product: $0, settings: saved.settings) }
        }
    }

    func result(for merchant: Merchant, date: Date = .now) -> RecommendationResult {
        recommend(PurchaseContext(merchant: merchant, category: merchant.category,
                                  channel: merchant.defaultChannel, date: date))
    }

    func result(for category: SpendCategory, date: Date = .now) -> RecommendationResult {
        recommend(PurchaseContext(merchant: nil, category: category,
                                  channel: category.defaultChannel, date: date))
    }

    private func recommend(_ context: PurchaseContext) -> RecommendationResult {
        RecommendationEngine().recommend(for: context, wallet: wallet)
    }

    /// One or two sentences that make sense when Siri reads them aloud.
    /// `place` finishes the sentence, for example "at Costco" or "for dining".
    static func spokenAnswer(for result: RecommendationResult, place: String) -> String {
        guard let best = result.best else {
            if let excluded = result.excluded.first {
                return "None of your cards work \(place). \(excluded.reason)."
            }
            return "Your wallet is empty. Open CardPick and add the cards you own."
        }
        var answer = "Use \(best.card.fullName) \(place). It earns \(best.card.rateLabel(forRate: best.earnRate))"
        if !sameNumber(best.earnRate, best.effectivePercent) {
            answer += ", worth about \(RewardFormat.percent(best.effectivePercent))"
        }
        answer += "."
        if let condition = best.warnings.first(where: { $0.kind == .condition || $0.kind == .categoryMayVary }) {
            answer += " \(condition.message)."
        }
        // Some notes already end with a period.
        return answer.replacingOccurrences(of: "..", with: ".")
    }

    private static func sameNumber(_ lhs: Double, _ rhs: Double) -> Bool {
        RecommendationEngine.sameValue(lhs, rhs)
    }
}

/// Links that widgets use to open a category in the app, such as "cardpick://category/dining".
enum DeepLink {
    static func url(for category: SpendCategory) -> URL {
        URL(string: "cardpick://category/\(category.rawValue)")!
    }

    static func category(from url: URL) -> SpendCategory? {
        guard url.scheme == "cardpick", url.host() == "category" else { return nil }
        return SpendCategory(rawValue: url.lastPathComponent)
    }
}
