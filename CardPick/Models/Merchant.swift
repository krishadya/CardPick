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
    /// Other names people type, for example "TJ's" for Trader Joe's.
    var aliases: [String]
    var category: SpendCategory
    var categoryConfidence: CategoryConfidence
    /// True for merchants you can only buy from online (for example a streaming service).
    var onlineOnly: Bool
    /// Networks accepted in physical stores, if the merchant restricts them. `nil` means no known restriction.
    var inStoreNetworks: [CardNetwork]?
    /// A short explanation shown when the category may vary or a restriction applies.
    var note: String?
}
