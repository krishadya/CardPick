//
//  CardProduct.swift
//  CardPick
//
//  A credit card product from the bundled catalog (cards.json), with its reward
//  rules. These are read-only reference data, not the user's own cards.
//

import Foundation

/// Whether catalog data is placeholder prototype data or verified against official sources.
enum DataStatus: String, Codable, Hashable {
    case prototype
    case verified

    var displayName: String {
        switch self {
        case .prototype: return "Prototype data (not yet verified)"
        case .verified: return "Verified"
        }
    }
}

/// How a card's rewards are paid and what one unit is worth.
struct RewardProgram: Codable, Hashable {
    enum Kind: String, Codable, Hashable {
        case cashBack
        case points
    }

    var kind: Kind
    var name: String
    /// Value of one point in cents. Cash back is always 1 cent per 1%.
    var centsPerPoint: Double
    var valuationNote: String?
}

/// A spending limit after which a bonus rate stops applying.
struct SpendingCap: Codable, Hashable {
    enum Period: String, Codable, Hashable {
        case month
        case quarter
        case year
    }

    var amount: Double
    var period: Period
    /// The earn rate after the cap is reached (usually the card's base rate).
    var rateAfterCap: Double
}

/// One way a card earns more than its base rate.
struct RewardRule: Codable, Hashable, Identifiable {
    var id: String
    /// Plain-language description, shown as the reason a card wins.
    var title: String
    /// Earn rate: percent for cash back, points per dollar for points cards.
    var rate: Double
    /// Categories this rule applies to.
    var categories: [SpendCategory]
    /// Purchase channels this rule applies to. `nil` means both in store and online.
    var channels: [PurchaseChannel]?
    /// Specific merchants this rule applies to regardless of category (for example a store card).
    var merchantIDs: [String]?
    /// Merchants excluded from this rule even if their category matches.
    var excludedMerchantIDs: [String]?
    /// True if the rule only applies while the user has the card's membership (for example Prime).
    var requiresMembership: Bool?
    var cap: SpendingCap?
}

/// A link to the official page the card's data came from.
struct DataSource: Codable, Hashable {
    var title: String
    var url: URL
}

struct CardProduct: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var issuer: String
    var network: CardNetwork
    var annualFee: Double
    var program: RewardProgram
    /// Earn rate for purchases that match no rule.
    var baseRate: Double
    var baseRateDescription: String
    var rules: [RewardRule]
    var benefits: [String]
    var restrictions: [String]
    /// Name of a membership the card's rewards depend on, if any (for example "Amazon Prime").
    var membership: String?
    var art: CardArtStyle
    var sources: [DataSource]
    var dataStatus: DataStatus
    /// Date the data was checked against official sources, as "YYYY-MM-DD".
    var verifiedOn: String?

    /// Full name including the issuer, for example "Chase Freedom Unlimited".
    var fullName: String { "\(issuer) \(name)" }

    /// The value of an earn rate as a percent of the purchase.
    /// For example 3x points worth 1 cent each = 3%.
    func effectivePercent(forRate rate: Double) -> Double {
        switch program.kind {
        case .cashBack: return rate
        case .points: return rate * program.centsPerPoint
        }
    }

    /// The highest effective percent the card can earn on any rule.
    var bestEffectivePercent: Double {
        let ruleRates = rules.map { effectivePercent(forRate: $0.rate) }
        return ([effectivePercent(forRate: baseRate)] + ruleRates).max() ?? 0
    }
}
