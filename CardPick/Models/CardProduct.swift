//
//  CardProduct.swift
//  CardPick
//
//  A credit card product from the bundled catalog (cards.json), with its reward
//  rules. These are read-only reference data, not the user's own cards.
//
//  Everything that makes one card different from another lives in this data:
//  bonus rules, rotating schedules, selectable categories and membership
//  requirements. The recommendation engine never mentions a specific card.
//

import Foundation

/// Whether catalog data is placeholder prototype data or verified against official sources.
enum DataStatus: String, Codable, Hashable {
    case prototype
    case verified

    var displayName: String {
        switch self {
        case .prototype: return "Prototype data (not yet verified)"
        case .verified: return "Verified against official issuer websites"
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
    /// How the value was chosen and where it comes from.
    var valuationNote: String?
}

/// A spending limit after which a bonus rate stops applying.
struct SpendingCap: Codable, Hashable {
    enum Period: String, Codable, Hashable {
        case month
        case quarter
        case year

        var displayName: String {
            switch self {
            case .month: return "month"
            case .quarter: return "quarter"
            case .year: return "year"
            }
        }
    }

    var amount: Double
    var period: Period
    /// The earn rate after the cap is reached (usually the card's base rate).
    var rateAfterCap: Double
    /// Set when several bonus categories share one cap, for example
    /// "combined with grocery stores and wholesale clubs".
    var sharedWith: String?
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
    /// True if the rule applies to every category except `excludedCategories`
    /// (for example "any purchase made online").
    var appliesToAllCategories: Bool?
    var excludedCategories: [SpendCategory]?
    /// Purchase channels this rule applies to. `nil` means both in store and online.
    var channels: [PurchaseChannel]?
    /// Specific merchants this rule applies to regardless of category.
    var merchantIDs: [String]?
    /// Merchants excluded from this rule even if their category matches.
    var excludedMerchantIDs: [String]?
    /// True if the rule needs the card's membership (for example Amazon Prime).
    var requiresMembership: Bool?
    /// The rate earned instead when the user doesn't have the membership.
    var rateWithoutMembership: Double?
    /// For cards with a selectable category: the choice this rule belongs to.
    var choiceID: String?
    var cap: SpendingCap?
    /// Last day a limited-time rule applies, as "YYYY-MM-DD".
    var validUntil: String?
    /// A condition the user should know about when this rule wins.
    var conditionNote: String?
    /// A few words for "Best for ..." summaries, used when the categories alone
    /// don't describe the rule (for example a reward at specific merchants).
    var shortLabel: String?
}

/// A bonus category the cardholder picks themselves (for example on the
/// Bank of America Customized Cash Rewards card).
struct RewardChoice: Codable, Hashable, Identifiable {
    var id: String
    var title: String
}

/// One period of a rotating-category program, for example October–December 2026.
struct RotatingPeriod: Codable, Hashable, Identifiable {
    var id: String
    /// "Oct–Dec 2026".
    var title: String
    /// First and last day, as "YYYY-MM-DD".
    var start: String
    var end: String
    /// "Restaurants, Entertainment and Utilities", as the issuer words it.
    var categoryTitle: String
    var categories: [SpendCategory]
    /// Merchants the issuer says don't qualify in this period.
    var excludedMerchantIDs: [String]?
    var note: String?
}

/// Quarterly bonus categories that change during the year and must be activated.
struct RotatingProgram: Codable, Hashable {
    var rate: Double
    var cap: SpendingCap
    var requiresActivation: Bool
    var periods: [RotatingPeriod]
    /// Shown when no period has been announced for today's date.
    var upcomingNote: String?
}

/// A membership the card depends on, such as Amazon Prime or Costco.
struct CardMembership: Codable, Hashable {
    var name: String
    /// True if rewards change without the membership (so CardPick asks about it).
    var affectsRewards: Bool
    var note: String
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
    var annualFeeNote: String?
    var foreignTransactionFee: String?
    var program: RewardProgram
    /// Earn rate for purchases that match no rule.
    var baseRate: Double
    var baseRateDescription: String
    var rules: [RewardRule]
    var choices: [RewardChoice]?
    var defaultChoiceID: String?
    var rotating: RotatingProgram?
    var membership: CardMembership?
    /// Welcome bonuses and intro rates. Shown on the card page, never used in recommendations.
    var introOffers: [String]
    var benefits: [String]
    var restrictions: [String]
    var art: CardArtStyle
    var sources: [DataSource]
    var dataStatus: DataStatus
    /// Date the data was checked against official sources, as "YYYY-MM-DD".
    var verifiedOn: String?

    /// Full name including the issuer, for example "Chase Freedom Unlimited".
    var fullName: String {
        name.hasPrefix(issuer) ? name : "\(issuer) \(name)"
    }

    /// The value of an earn rate as a percent of the purchase.
    /// For example 3x points worth 1 cent each = 3%.
    func effectivePercent(forRate rate: Double) -> Double {
        switch program.kind {
        case .cashBack: return rate
        case .points: return rate * program.centsPerPoint
        }
    }

    /// The highest ongoing effective percent the card can earn.
    var bestEffectivePercent: Double {
        let rates = [baseRate] + rules.filter { $0.validUntil == nil }.map(\.rate) + [rotating?.rate].compactMap { $0 }
        return rates.map(effectivePercent(forRate:)).max() ?? 0
    }

    /// True if the user can change something that affects this card's rewards.
    var hasSettings: Bool {
        choices?.isEmpty == false || rotating?.requiresActivation == true || membership?.affectsRewards == true
    }

    func choice(id: String?) -> RewardChoice? {
        choices?.first { $0.id == (id ?? defaultChoiceID) }
    }
}

/// Reads the "YYYY-MM-DD" dates used in the catalog.
enum CatalogDate {
    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "America/Los_Angeles")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func date(_ text: String) -> Date? {
        formatter.date(from: text)
    }

    /// True if `date` falls on or between the two days (the whole last day counts).
    static func contains(_ date: Date, from start: String, through end: String) -> Bool {
        guard let startDate = self.date(start), let endDate = self.date(end) else { return false }
        let endOfLastDay = endDate.addingTimeInterval(24 * 60 * 60)
        return date >= startDate && date < endOfLastDay
    }

    /// True if `date` is on or before the given day.
    static func isOnOrBefore(_ date: Date, _ day: String) -> Bool {
        guard let dayDate = self.date(day) else { return false }
        return date < dayDate.addingTimeInterval(24 * 60 * 60)
    }

    /// "Dec 15, 2026" for display.
    static func display(_ text: String) -> String {
        guard let date = date(text) else { return text }
        return date.formatted(.dateTime.month(.abbreviated).day().year())
    }
}

extension RotatingProgram {
    /// The period covering `date`, if the issuer has announced one.
    func period(on date: Date) -> RotatingPeriod? {
        periods.first { CatalogDate.contains(date, from: $0.start, through: $0.end) }
    }

    /// The next announced period after `date`, if any.
    func nextPeriod(after date: Date) -> RotatingPeriod? {
        periods
            .filter { CatalogDate.date($0.start).map { $0 > date } ?? false }
            .min { $0.start < $1.start }
    }
}
