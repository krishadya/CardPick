//
//  Merchant.swift
//  CardPick
//
//  A merchant from the bundled list (merchants.json) and the category
//  its purchases are usually classified as.
//

import Foundation

struct Merchant: Codable, Hashable, Identifiable {
    /// How sure we are about the merchant's category. Card issuers decide the
    /// category from the merchant's code, which CardPick cannot see.
    enum CategoryConfidence: String, Codable, Hashable {
        /// The merchant's main business makes the category clear.
        case typical
        /// Different issuers or locations may classify it differently.
        case mayVary
    }

    var id: String
    var name: String
    /// Other names, abbreviations and common misspellings, for example "TJ" for Trader Joe's.
    var aliases: [String]
    var category: SpendCategory
    var categoryConfidence: CategoryConfidence
    /// True for merchants you can only buy from online or in an app.
    var onlineOnly: Bool
    /// Credit card networks accepted in physical stores, if the merchant restricts them.
    /// `nil` means no known restriction.
    var inStoreNetworks: [CardNetwork]?
    /// Credit card networks accepted online, if the merchant restricts them.
    var onlineNetworks: [CardNetwork]?
    /// A short explanation shown when the category may vary or a restriction applies.
    var note: String?
    /// A short label for the merchant group shown in search results, for example "Coffee".
    var group: String?

    /// The accepted networks for a channel, or nil when there's no known restriction.
    func acceptedNetworks(for channel: PurchaseChannel) -> [CardNetwork]? {
        channel == .inStore ? inStoreNetworks : onlineNetworks
    }

    /// Where purchases at this merchant usually happen.
    var defaultChannel: PurchaseChannel {
        onlineOnly ? .online : category.defaultChannel
    }
}
