//
//  SpendCategory.swift
//  CardPick
//
//  The spending categories CardPick understands, and whether a purchase
//  happens in store or online.
//
//  Card issuers decide categories from a merchant's category code, and every
//  issuer groups codes a little differently. These categories are CardPick's
//  simplified grouping; each card's rules say which of them earn a bonus.
//

import Foundation

enum SpendCategory: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case dining
    case groceries
    case gas
    case evCharging
    case onlineShopping
    case travel
    case transit
    case streaming
    case entertainment
    case drugstores
    case warehouseClub
    case superstore
    case departmentStore
    case homeImprovement
    case shopping
    case utilities
    case other

    var id: String { rawValue }

    /// The seven categories shown as tiles on the Pick screen. A "More" tile shows the rest.
    static let quickPicks: [SpendCategory] = [
        .dining, .groceries, .gas, .onlineShopping,
        .transit, .streaming, .travel,
    ]

    /// Categories reached through the "More" tile.
    static var moreCategories: [SpendCategory] {
        allCases.filter { !quickPicks.contains($0) }
    }

    var displayName: String {
        switch self {
        case .dining: return "Dining"
        case .groceries: return "Groceries"
        case .gas: return "Gas"
        case .evCharging: return "EV charging"
        case .onlineShopping: return "Online shopping"
        case .travel: return "Travel"
        case .transit: return "Transit & rideshare"
        case .streaming: return "Streaming"
        case .entertainment: return "Entertainment"
        case .drugstores: return "Drugstores"
        case .warehouseClub: return "Wholesale clubs"
        case .superstore: return "Superstores"
        case .departmentStore: return "Department stores"
        case .homeImprovement: return "Home improvement"
        case .shopping: return "Shopping & retail"
        case .utilities: return "Utilities & phone"
        case .other: return "Everything else"
        }
    }

    /// A shorter name that fits under a category tile.
    var shortName: String {
        switch self {
        case .onlineShopping: return "Online"
        case .transit: return "Transit"
        case .drugstores: return "Drugstore"
        case .warehouseClub: return "Wholesale"
        case .evCharging: return "EV"
        case .departmentStore: return "Department"
        case .homeImprovement: return "Home"
        case .shopping: return "Shopping"
        case .utilities: return "Utilities"
        case .other: return "Other"
        default: return displayName
        }
    }

    /// One line explaining what the category covers, shown in the category list.
    var summary: String {
        switch self {
        case .dining: return "Restaurants, cafes, fast food and takeout"
        case .groceries: return "Supermarkets and grocery stores"
        case .gas: return "Gas stations"
        case .evCharging: return "Public EV charging stations"
        case .onlineShopping: return "Online stores and marketplaces"
        case .travel: return "Airlines, hotels, car rentals and travel sites"
        case .transit: return "Trains, buses, ferries, taxis, rideshare and parking"
        case .streaming: return "Video and music streaming subscriptions"
        case .entertainment: return "Movie theaters, live events and attractions"
        case .drugstores: return "Pharmacies and drugstores"
        case .warehouseClub: return "Costco, Sam's Club and other wholesale clubs"
        case .superstore: return "Target, Walmart and other supercenters"
        case .departmentStore: return "Macy's, Nordstrom and other department stores"
        case .homeImprovement: return "Hardware, home improvement and furniture stores"
        case .shopping: return "Clothing, electronics and other retail stores"
        case .utilities: return "Electricity, water, internet and phone bills"
        case .other: return "Anything that doesn't fit another category"
        }
    }

    /// SF Symbol shown for the category (available on iOS 17).
    var symbolName: String {
        switch self {
        case .dining: return "fork.knife"
        case .groceries: return "cart"
        case .gas: return "fuelpump"
        case .evCharging: return "bolt.car"
        case .onlineShopping: return "bag"
        case .travel: return "airplane"
        case .transit: return "tram"
        case .streaming: return "play.tv"
        case .entertainment: return "ticket"
        case .drugstores: return "cross.case"
        case .warehouseClub: return "shippingbox"
        case .superstore: return "storefront"
        case .departmentStore: return "building.2"
        case .homeImprovement: return "hammer"
        case .shopping: return "tshirt"
        case .utilities: return "bolt.horizontal"
        case .other: return "square.grid.2x2"
        }
    }

    /// Where purchases in this category usually happen, used as the starting
    /// choice on the results screen. Users can always switch.
    var defaultChannel: PurchaseChannel {
        switch self {
        case .onlineShopping, .streaming, .utilities: return .online
        default: return .inStore
        }
    }
}

/// Whether the purchase is made in a physical store or online.
/// Some rewards only apply to one of them.
enum PurchaseChannel: String, Codable, CaseIterable, Identifiable, Hashable {
    case inStore
    case online

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .inStore: return "In store"
        case .online: return "Online"
        }
    }
}
