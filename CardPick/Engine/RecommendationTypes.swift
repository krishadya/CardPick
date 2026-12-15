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
}

/// One of the user's cards together with its settings.
struct WalletCard: Hashable {
    var product: CardProduct
    var settings: CardSettings
}

/// A condition the user should know about, such as a spending cap.
struct RecommendationWarning: Hashable, Identifiable {
    enum Kind: Hashable {
        case spendingCap
        case amountAboveCap
    }

    let kind: Kind
    let message: String
    var id: String { message }
}

/// How well one card does for the purchase.
struct Recommendation: Hashable, Identifiable {
    let card: CardProduct
    /// The bonus rule that applied, or nil if the card earns its base rate.
    let appliedRule: RewardRule?
    /// Earn rate in the card's own units (percent or points per dollar).
    let earnRate: Double
    /// Value of the earn rate as a percent of the purchase, used for ranking.
    let effectivePercent: Double
    /// Estimated reward in dollars, when the user entered an amount.
    let estimatedReward: Double?
    /// Plain-language reason, for example "3% cash back at U.S. supermarkets".
    let reason: String
    let warnings: [RecommendationWarning]

    var id: String { card.id }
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

    /// True when the top two cards earn exactly the same.
    var isTie: Bool {
        ranked.count > 1 && RecommendationEngine.sameValue(ranked[0].effectivePercent, ranked[1].effectivePercent)
    }
}
