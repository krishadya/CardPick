//
//  NearbyMatcher.swift
//  CardPick
//
//  Connects a place from Apple Maps to CardPick's data: first by name to a known
//  merchant, otherwise by the kind of place to a spending category.
//

import MapKit

enum NearbyMatcher {
    /// Shops and gas, and the category each kind of place usually earns.
    static let shopCategories: [MKPointOfInterestCategory: SpendCategory] = [
        .store: .shopping,
        .foodMarket: .groceries,
        .pharmacy: .drugstores,
        .gasStation: .gas,
        .evCharger: .evCharging,
    ]

    /// Food, fun and hotels. Places in neither list, such as parking lots and
    /// schools, are left out of the search.
    static let outingCategories: [MKPointOfInterestCategory: SpendCategory] = [
        .restaurant: .dining, .cafe: .dining, .bakery: .dining, .brewery: .dining, .winery: .dining, .nightlife: .dining,
        .movieTheater: .entertainment, .museum: .entertainment,
        .amusementPark: .entertainment, .aquarium: .entertainment, .zoo: .entertainment,
        .hotel: .travel,
    ]

    /// Kinds of shops that Maps and CardPick may label differently. For example,
    /// Maps can call Costco a store while CardPick knows it as a wholesale club.
    private static let shops: Set<SpendCategory> = [
        .groceries, .superstore, .warehouseClub, .departmentStore, .homeImprovement, .shopping, .drugstores,
    ]

    /// Finds the merchant with this name, for example "Trader Joe's" for "Trader Joe's Market".
    /// The kind of place must agree, so "Shell Beach Cafe" isn't mistaken for a Shell gas station.
    static func merchant(named placeName: String, category: SpendCategory, in merchants: [Merchant]) -> Merchant? {
        let place = MerchantSearch.normalize(placeName)
        var best: (merchant: Merchant, length: Int)?
        for merchant in merchants where !merchant.onlineOnly && isCompatible(merchant.category, category) {
            for name in [merchant.name] + merchant.aliases {
                let candidate = MerchantSearch.normalize(name)
                let isMatch = place == candidate || (candidate.count >= 4 && place.hasPrefix(candidate + " "))
                // The longest matching name is the most specific one.
                if isMatch, candidate.count > (best?.length ?? 0) {
                    best = (merchant, candidate.count)
                }
            }
        }
        return best?.merchant
    }

    private static func isCompatible(_ lhs: SpendCategory, _ rhs: SpendCategory) -> Bool {
        lhs == rhs || (shops.contains(lhs) && shops.contains(rhs))
    }
}
