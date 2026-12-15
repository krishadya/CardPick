//
//  CatalogLoadingTests.swift
//  CardPickTests
//
//  Checks that the bundled JSON catalogs load and are internally consistent.
//

import Foundation
import Testing
@testable import CardPick

@Suite("Catalog loading")
struct CatalogLoadingTests {

    @Test func bundledCardsDecode() throws {
        let file = try CatalogLoader.loadBundled(CardCatalogFile.self, named: "cards")
        #expect(file.cards.count == 3)
        #expect(Set(file.cards.map(\.id)).count == file.cards.count, "Card IDs must be unique")
    }

    @Test func prototypeDataIsClearlyLabeled() throws {
        let file = try CatalogLoader.loadBundled(CardCatalogFile.self, named: "cards")
        #expect(file.dataStatus == .prototype)
        #expect(file.notice.contains("PROTOTYPE"))
        for card in file.cards {
            #expect(card.dataStatus == .prototype, "\(card.id) should be marked prototype")
            #expect(card.verifiedOn == nil, "Prototype cards must not claim a verification date")
        }
    }

    @Test func everyCardIsUsable() throws {
        let file = try CatalogLoader.loadBundled(CardCatalogFile.self, named: "cards")
        for card in file.cards {
            #expect(card.baseRate > 0, "\(card.id) needs a base rate")
            #expect(card.art.gradient.count >= 2, "\(card.id) needs at least two gradient colors")
            #expect(!card.sources.isEmpty, "\(card.id) needs a source link")
            for rule in card.rules {
                #expect(rule.rate > 0, "\(rule.id) needs a positive rate")
                #expect(!rule.categories.isEmpty || !(rule.merchantIDs ?? []).isEmpty,
                        "\(rule.id) must apply to a category or a merchant")
            }
        }
    }

    @Test func bundledMerchantsDecode() throws {
        let file = try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants")
        #expect(file.merchants.count >= 15)
        #expect(Set(file.merchants.map(\.id)).count == file.merchants.count, "Merchant IDs must be unique")
        for merchant in file.merchants where merchant.categoryConfidence == .mayVary {
            #expect(merchant.note != nil, "\(merchant.id) should explain why its category may vary")
        }
    }

    @Test func ruleMerchantReferencesExist() throws {
        let cards = try CatalogLoader.loadBundled(CardCatalogFile.self, named: "cards").cards
        let merchantIDs = Set(try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants").merchants.map(\.id))
        let referenced = cards.flatMap(\.rules).flatMap { ($0.merchantIDs ?? []) + ($0.excludedMerchantIDs ?? []) }
        for id in referenced {
            #expect(merchantIDs.contains(id), "Rule references unknown merchant \(id)")
        }
    }

    @Test func malformedJSONThrows() {
        #expect(throws: (any Error).self) {
            try CatalogLoader.decode(CardCatalogFile.self, from: Data("{ not json".utf8))
        }
    }

    @Test func missingFileThrows() {
        #expect(throws: CatalogLoader.LoadError.self) {
            try CatalogLoader.loadBundled(CardCatalogFile.self, named: "does-not-exist")
        }
    }

    @Test func storeLoadsBundledData() {
        let store = CatalogStore()
        #expect(store.loadErrorMessage == nil)
        #expect(store.cards.count == 3)
        #expect(store.card(id: "wells-fargo-active-cash")?.name == "Active Cash")
        #expect(store.merchant(id: "costco")?.inStoreNetworks == [.visa])
    }

    @Test func pointsAreConvertedToEffectivePercent() throws {
        let store = CatalogStore()
        let freedom = try #require(store.card(id: "chase-freedom-unlimited"))
        #expect(freedom.program.kind == .points)
        #expect(freedom.effectivePercent(forRate: 3) == 3 * freedom.program.centsPerPoint)
    }
}
