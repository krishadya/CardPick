//
//  UserModels.swift
//  CardPick
//
//  SwiftData models for the user's own data: the cards they own and their
//  recent searches. Only card product IDs are stored, never card numbers.
//

import Foundation
import SwiftData

/// User choices that change how a card earns rewards.
struct CardSettings: Hashable {
    /// For cards where the user picks a bonus category: the chosen `RewardChoice` id.
    /// `nil` means the card's default choice.
    var selectedChoiceID: String?
    /// Rotating-category periods the user has activated, by `RotatingPeriod` id.
    var activatedPeriodIDs: Set<String>
    /// For cards whose rewards depend on a membership such as Amazon Prime.
    var hasMembership: Bool

    static let standard = CardSettings(selectedChoiceID: nil, activatedPeriodIDs: [], hasMembership: true)
}

/// A card the user owns, identified by its catalog ID.
@Model
final class OwnedCard {
    @Attribute(.unique) var cardID: String
    var addedAt: Date
    /// The chosen bonus category id (named for the original prototype field).
    var selectedCategoryRaw: String?
    /// Activated rotating periods, as comma-separated ids.
    var activatedPeriodsRaw: String?
    var hasMembership: Bool

    init(cardID: String, addedAt: Date = .now) {
        self.cardID = cardID
        self.addedAt = addedAt
        self.selectedCategoryRaw = nil
        self.activatedPeriodsRaw = nil
        self.hasMembership = true
    }

    var activatedPeriodIDs: Set<String> {
        get { Set((activatedPeriodsRaw ?? "").split(separator: ",").map(String.init)) }
        set { activatedPeriodsRaw = newValue.isEmpty ? nil : newValue.sorted().joined(separator: ",") }
    }

    var settings: CardSettings {
        CardSettings(selectedChoiceID: selectedCategoryRaw,
                     activatedPeriodIDs: activatedPeriodIDs,
                     hasMembership: hasMembership)
    }
}

/// A past search. It stores the question, not the answer, so repeating it
/// recalculates with the user's current wallet.
@Model
final class SearchHistoryEntry {
    /// Only this many searches are kept.
    static let limit = 25

    var createdAt: Date
    /// Catalog merchant ID, or nil for a category search or an unknown merchant.
    var merchantID: String?
    /// A merchant name the user typed that isn't in the catalog.
    var customMerchantName: String?
    /// What the user searched for: a merchant name, typed text or a category name.
    var title: String
    var categoryRaw: String
    var channelRaw: String
    var amount: Double?
    /// The winning card when the search was made, shown in the history list.
    var bestCardID: String?

    init(merchantID: String?, customMerchantName: String?, title: String, category: SpendCategory,
         channel: PurchaseChannel, amount: Double?, bestCardID: String?, createdAt: Date = .now) {
        self.merchantID = merchantID
        self.customMerchantName = customMerchantName
        self.title = title
        self.categoryRaw = category.rawValue
        self.channelRaw = channel.rawValue
        self.amount = amount
        self.bestCardID = bestCardID
        self.createdAt = createdAt
    }

    var category: SpendCategory {
        get { SpendCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var channel: PurchaseChannel {
        get { PurchaseChannel(rawValue: channelRaw) ?? .inStore }
        set { channelRaw = newValue.rawValue }
    }
}
