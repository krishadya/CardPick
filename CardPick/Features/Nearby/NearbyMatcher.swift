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

    /// The merchants with their names already cleaned up, so matching a whole list of places is quick.
    struct Index {
        private let entries: [(merchant: Merchant, names: [String])]

        init(_ merchants: [Merchant]) {
            entries = merchants.filter { !$0.onlineOnly }.map { merchant in
                (merchant, ([merchant.name] + merchant.aliases).map(MerchantSearch.normalize))
            }
        }

        /// Finds the merchant with this name, for example "Trader Joe's" for "Trader Joe's Market".
        /// The kind of place must agree, so "Shell Beach Cafe" isn't mistaken for a Shell gas station.
        func merchant(named placeName: String, category: SpendCategory) -> Merchant? {
            let place = MerchantSearch.normalize(placeName)
            var best: (merchant: Merchant, length: Int)?
            for entry in entries where isCompatible(entry.merchant.category, category) {
                for candidate in entry.names {
                    let isMatch = place == candidate || (candidate.count >= 4 && place.hasPrefix(candidate + " "))
                    // The longest matching name is the most specific one.
                    if isMatch, candidate.count > (best?.length ?? 0) {
                        best = (entry.merchant, candidate.count)
                    }
                }
            }
            return best?.merchant
        }
    }

    private static func isCompatible(_ lhs: SpendCategory, _ rhs: SpendCategory) -> Bool {
        lhs == rhs || (shops.contains(lhs) && shops.contains(rhs))
    }
}
