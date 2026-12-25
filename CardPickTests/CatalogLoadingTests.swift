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
        #expect(file.cards.count == 25)
        #expect(Set(file.cards.map(\.id)).count == file.cards.count, "Card IDs must be unique")
        #expect(Set(file.cards.map(\.id)) == [
            "chase-freedom-unlimited", "amex-blue-cash-everyday", "capital-one-quicksilver",
            "bofa-customized-cash", "discover-it-cash-back", "wells-fargo-active-cash",
            "capital-one-savor", "amazon-prime-visa", "costco-anywhere-visa", "chase-sapphire-preferred",
            "chase-freedom-flex", "chase-sapphire-reserve", "citi-double-cash", "citi-strata-premier",
            "amex-gold", "amex-blue-cash-preferred", "amex-platinum", "capital-one-venture",
            "capital-one-venture-x", "wells-fargo-autograph", "bofa-unlimited-cash", "bofa-travel-rewards",
            "apple-card", "target-circle-card", "paypal-cashback-mastercard",
        ])
    }

    @Test func everyCardIsVerifiedWithOfficialSources() throws {
        let file = try CatalogLoader.loadBundled(CardCatalogFile.self, named: "cards")
        #expect(file.dataStatus == .verified)
        for card in file.cards {
            #expect(card.dataStatus == .verified, "\(card.id) should be verified")
            #expect(card.verifiedOn.flatMap(CatalogDate.date) != nil, "\(card.id) needs a valid verification date")
            for source in card.sources {
                #expect(source.url.scheme == "https", "\(card.id) sources must be https links")
            }
        }
    }

    @Test func selectableAndRotatingDataIsConsistent() throws {
        let cards = try CatalogLoader.loadBundled(CardCatalogFile.self, named: "cards").cards
        for card in cards {
            let choiceIDs = Set((card.choices ?? []).map(\.id))
            if let defaultChoice = card.defaultChoiceID {
                #expect(choiceIDs.contains(defaultChoice), "\(card.id) default choice must exist")
            }
            for rule in card.rules {
                if let choiceID = rule.choiceID {
                    #expect(choiceIDs.contains(choiceID), "\(rule.id) refers to an unknown choice")
                }
                if let validUntil = rule.validUntil {
                    #expect(CatalogDate.date(validUntil) != nil, "\(rule.id) has an invalid end date")
                }
            }
            for period in card.rotating?.periods ?? [] {
                let start = try #require(CatalogDate.date(period.start))
                let end = try #require(CatalogDate.date(period.end))
                #expect(start < end, "\(period.id) must start before it ends")
                #expect(!period.categories.isEmpty)
            }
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
                #expect(!rule.categories.isEmpty || !(rule.merchantIDs ?? []).isEmpty || rule.appliesToAllCategories == true,
                        "\(rule.id) must apply to a category or a merchant")
            }
        }
    }

    @Test func everyCardHasAReadableSummary() throws {
        let cards = try CatalogLoader.loadBundled(CardCatalogFile.self, named: "cards").cards
        for card in cards {
            #expect(card.bestForText.count > "Best for ".count + 2, "\(card.id): \(card.bestForText)")
        }
        let byID = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
        #expect(byID["amazon-prime-visa"]?.bestForText == "Best for Amazon and Whole Foods")
        #expect(byID["costco-anywhere-visa"]?.bestForText == "Best for gas at Costco")
        #expect(byID["bofa-customized-cash"]?.bestForText == "Best for a category you choose")
    }

    @Test func bundledMerchantsDecode() throws {
        let file = try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants")
        #expect(file.merchants.count >= 100)
        #expect(Set(file.merchants.map(\.id)).count == file.merchants.count, "Merchant IDs must be unique")
        for merchant in file.merchants where merchant.categoryConfidence == .mayVary {
            #expect(merchant.note != nil, "\(merchant.id) should explain why its category may vary")
        }
    }

    @Test func ruleMerchantReferencesExist() throws {
        let cards = try CatalogLoader.loadBundled(CardCatalogFile.self, named: "cards").cards
        let merchantIDs = Set(try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants").merchants.map(\.id))
        var referenced: [String] = []
        for rule in cards.flatMap(\.rules) {
            referenced += rule.merchantIDs ?? []
            referenced += rule.excludedMerchantIDs ?? []
        }
        for period in cards.flatMap({ $0.rotating?.periods ?? [] }) {
            referenced += period.excludedMerchantIDs ?? []
        }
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
        #expect(store.cards.count == 25)
        #expect(store.merchants.count >= 100)
        #expect(store.card(id: "wells-fargo-active-cash")?.name == "Active Cash")
        #expect(store.merchant(id: "costco")?.inStoreNetworks == [.visa])
        #expect(store.merchant(id: "costco")?.onlineNetworks == [.visa, .mastercard])
    }

    @Test func pointsAreValuedConservatively() throws {
        let store = CatalogStore()
        let sapphire = try #require(store.card(id: "chase-sapphire-preferred"))
        #expect(sapphire.program.kind == .points)
        #expect(sapphire.program.centsPerPoint == 1, "Uses Chase's documented 1-cent cash value")
        #expect(sapphire.effectivePercent(forRate: 3) == 3)
        for card in store.cards where card.program.kind == .points {
            #expect(card.program.centsPerPoint <= 1, "\(card.id) should use a conservative cash value")
            #expect(card.program.valuationNote != nil, "\(card.id) should explain its point value")
        }
    }

    @Test func onlineOnlyMerchantsDefaultToOnline() {
        let store = CatalogStore()
        for merchant in store.merchants where merchant.onlineOnly {
            #expect(merchant.defaultChannel == .online, "\(merchant.id)")
        }
        #expect(store.merchant(id: "netflix")?.defaultChannel == .online)
        #expect(SpendCategory.streaming.defaultChannel == .online)
        #expect(SpendCategory.dining.defaultChannel == .inStore)
    }

    @Test func requestedBayAreaMerchantsArePresent() {
        let store = CatalogStore()
        for id in ["bart", "muni", "caltrain", "clipper", "uber", "lyft", "waymo", "zipcar",
                   "claude", "chatgpt", "trader-joes", "costco", "in-n-out", "philz", "berkeley-bowl"] {
            #expect(store.merchant(id: id) != nil, "Missing \(id)")
        }
    }
}
