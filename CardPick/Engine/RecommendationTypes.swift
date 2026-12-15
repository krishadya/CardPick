//
//  RecommendationTypes.swift
//  CardPick
//
//  The inputs and outputs of the recommendation engine.
//

import Foundation

/// Describes the purchase the user is about to make.
struct PurchaseContext: Hashable {
    /// The merchant, or nil when the user picked only a category.
    var merchant: Merchant?
    var category: SpendCategory
    var channel: PurchaseChannel
    /// Optional purchase amount in US dollars.
    var amount: Double?
    /// The day of the purchase. Rotating categories and limited-time offers depend on it.
    var date: Date = .now
}

/// One of the user's cards together with its settings.
struct WalletCard: Hashable {
    var product: CardProduct
    var settings: CardSettings
}

/// Something the user should know about a card's estimate.
struct RecommendationNote: Hashable, Identifiable {
    enum Kind: Hashable {
        /// A bonus stops after a spending limit.
        case spendingCap
        /// The entered amount is above the cap, so the estimate already accounts for the lower rate.
        case amountAboveCap
        /// The bonus depends on how the merchant's purchase is classified.
        case categoryMayVary
        /// A rule-specific condition, such as an issuer definition.
        case condition
        /// A limited-time offer.
        case limitedTime
        /// The user could earn more by changing a card setting (activation, category or membership).
        case tip
    }

    let kind: Kind
    let message: String
    var id: String { message }

    /// Tips are suggestions, not conditions on the shown estimate.
    var isWarning: Bool { kind != .tip }
}

/// How well one card does for the purchase.
struct Recommendation: Hashable, Identifiable {
    let card: CardProduct
    /// Plain-language reason, for example "3% cash back at U.S. supermarkets".
    let reason: String
    /// True if the card earns its everyday base rate (no bonus applies).
    let isBaseRate: Bool
    /// Earn rate in the card's own units (percent or points per dollar).
    let earnRate: Double
    /// Value of the earn rate as a percent of the purchase, used for ranking.
    let effectivePercent: Double
    /// Estimated reward in dollars, when the user entered an amount.
    let estimatedReward: Double?
    let notes: [RecommendationNote]

    var id: String { card.id }

    /// Warnings that affect this estimate (tips excluded).
    var warnings: [RecommendationNote] { notes.filter(\.isWarning) }
    var tips: [RecommendationNote] { notes.filter { !$0.isWarning } }

    /// True if the estimate depends on a condition (classification, activation,
    /// a limited-time offer, an issuer definition) rather than a guaranteed base rate.
    var isConditional: Bool {
        notes.contains { [.categoryMayVary, .condition, .limitedTime].contains($0.kind) }
    }

    /// The value used for ranking: dollars when there's an amount, otherwise percent.
    var rankingValue: Double {
        estimatedReward ?? effectivePercent
    }
}

/// A card that can't be used for this purchase, with the reason.
struct ExcludedCard: Hashable, Identifiable {
    let card: CardProduct
    let reason: String

    var id: String { card.id }
}

struct RecommendationResult: Hashable {
    /// Usable cards, best first.
    let ranked: [Recommendation]
    /// Cards that can't be used here, such as a network the merchant doesn't accept.
    let excluded: [ExcludedCard]

    var best: Recommendation? { ranked.first }
    var others: [Recommendation] { Array(ranked.dropFirst()) }

    /// Cards that earn exactly as much as the best card (not including the best card).
    var tiedWithBest: [Recommendation] {
        guard let best else { return [] }
        return others.filter { RecommendationEngine.sameValue($0.rankingValue, best.rankingValue) }
    }

    var isTie: Bool { !tiedWithBest.isEmpty }

    /// The best card that earns less than the winner, used for "earns more than" comparisons.
    var nextBest: Recommendation? {
        guard let best else { return nil }
        return others.first { !RecommendationEngine.sameValue($0.rankingValue, best.rankingValue) }
    }

    /// How much more the winner earns than the next-best card, in dollars (with an amount)
    /// or percentage points (without one). Nil when there's nothing meaningful to compare.
    var advantage: Double? {
        guard let best, let nextBest, !isTie else { return nil }
        let difference = best.rankingValue - nextBest.rankingValue
        return difference >= 0.005 ? difference : nil
    }
}
