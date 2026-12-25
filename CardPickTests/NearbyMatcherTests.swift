//
//  NearbyMatcherTests.swift
//  CardPickTests
//
//  Checks that places from Apple Maps are matched to the right merchants.
//

import Testing
@testable import CardPick

@Suite("Nearby store matching")
struct NearbyMatcherTests {
    private let merchants = CatalogStore().merchants

    private func match(_ name: String, _ category: SpendCategory) -> String? {
        NearbyMatcher.Index(merchants).merchant(named: name, category: category)?.id
    }

    @Test func matchesKnownStores() {
        #expect(match("Trader Joe's", .groceries) == "trader-joes")
        #expect(match("Costco Wholesale", .shopping) == "costco")
        #expect(match("Philz Coffee", .dining) == "philz")
        #expect(match("76", .gas) == "76")
        #expect(match("Bi-Rite Creamery", .dining) == "bi-rite-creamery")
        #expect(match("SFMOMA", .entertainment) == "sfmoma")
    }

    @Test func theKindOfPlaceMustAgree() {
        #expect(match("Shell", .gas) == "shell")
        #expect(match("Shell Beach Cafe", .dining) == nil)
        #expect(match("Target", .dining) == nil)
    }

    @Test func partialWordsAndUnknownStoresDoNotMatch() {
        #expect(match("Targeted Fitness Gear", .shopping) == nil)
        #expect(match("Corner Family Market", .groceries) == nil)
    }

    @Test func knownStoresAreNeverCrowdedOut() {
        let costco = merchants.first { $0.id == "costco" }
        func store(_ name: String, _ merchant: Merchant?, _ distance: Double) -> NearbyStore {
            NearbyStore(name: name, merchant: merchant, category: .shopping, latitude: 0, longitude: 0, distance: distance)
        }
        let stores = [store("Costco", costco, 500), store("B", nil, 20), store("A", nil, 10)]
        #expect(NearbyModel.closest(stores, limit: 2).map(\.name) == ["A", "Costco"])
    }

    @Test func unknownStoresKeepTheirNameAndCategory() {
        let store = NearbyStore(name: "Corner Cafe", merchant: nil, category: .dining,
                                latitude: 37.78, longitude: -122.41, distance: 100)
        #expect(store.query == PickQuery(customName: "Corner Cafe", category: .dining, channel: .inStore))
    }
}
