//
//  OnboardingDemo.swift
//  CardPick
//
//  The examples shown on the "Pick in seconds" page. The answers come from the real
//  catalog and recommendation engine, so onboarding never shows a made-up rate.
//

import Foundation

struct OnboardingDemo {
    /// One store and how each demo card does there.
    struct Example: Identifiable {
        let merchant: Merchant
        let best: Recommendation
        /// Every demo card's result, in the order of `cards`.
        let results: [Recommendation]

        var id: String { merchant.id }
    }

    /// Three everyday cards with different strengths.
    static let cardIDs = ["amex-blue-cash-everyday", "chase-freedom-unlimited", "wells-fargo-active-cash"]
    /// Stores where a different one of those cards wins each time.
    static let merchantIDs = ["trader-joes", "chipotle", "best-buy"]

    let cards: [CardProduct]
    let examples: [Example]

    init(catalog: CatalogStore, date: Date = .now) {
        let cards = Self.cardIDs.compactMap { catalog.card(id: $0) }
        let wallet = cards.map { WalletCard(product: $0, settings: .standard) }
        self.cards = cards
        examples = Self.merchantIDs.compactMap { catalog.merchant(id: $0) }.compactMap { merchant in
            let context = PurchaseContext(merchant: merchant, category: merchant.category,
                                          channel: .inStore, date: date)
            let result = RecommendationEngine().recommend(for: context, wallet: wallet)
            guard let best = result.best else { return nil }
            let results = cards.compactMap { card in result.ranked.first { $0.card.id == card.id } }
            return Example(merchant: merchant, best: best, results: results)
        }
    }
}
