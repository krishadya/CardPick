//
//  SpendCategory.swift
//  CardPick
//
//  The spending categories CardPick understands, and whether a purchase
//  happens in store or online.
//

import Foundation

enum SpendCategory: String, Codable, CaseIterable, Identifiable, Hashable {
    case dining
    case groceries
    case gas
    case onlineShopping
    case travel
    case streaming
    case drugstores
    case entertainment
    case transit
    case superstore
    case warehouseClub
    case other

    var id: String { rawValue }

    /// The eight categories shown as quick tiles on the Pick screen.
    static let quickPicks: [SpendCategory] = [
        .dining, .groceries, .gas, .onlineShopping,
        .travel, .streaming, .drugstores, .other,
    ]

    var displayName: String {
        switch self {
        case .dining: return "Dining"
        case .groceries: return "Groceries"
        case .gas: return "Gas"
        case .onlineShopping: return "Online shopping"
        case .travel: return "Travel"
        case .streaming: return "Streaming"
        case .drugstores: return "Drugstores"
        case .entertainment: return "Entertainment"
        case .transit: return "Transit"
        case .superstore: return "Superstore"
        case .warehouseClub: return "Warehouse club"
        case .other: return "Everything else"
        }
    }

    /// A shorter name that fits under a category tile.
    var shortName: String {
        switch self {
        case .onlineShopping: return "Online"
        case .drugstores: return "Drugstore"
        case .other: return "Other"
        default: return displayName
        }
    }

    /// SF Symbol shown for the category (available on iOS 17).
    var symbolName: String {
        switch self {
        case .dining: return "fork.knife"
        case .groceries: return "cart"
        case .gas: return "fuelpump"
        case .onlineShopping: return "bag"
        case .travel: return "airplane"
        case .streaming: return "play.tv"
        case .drugstores: return "cross.case"
        case .entertainment: return "ticket"
        case .transit: return "tram"
        case .superstore: return "storefront"
        case .warehouseClub: return "shippingbox"
        case .other: return "square.grid.2x2"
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
