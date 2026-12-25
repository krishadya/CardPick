//
//  MerchantSearchTests.swift
//  CardPickTests
//
//  Checks that merchant search is fast to type and forgiving.
//

import Testing
@testable import CardPick

@Suite("Merchant search")
struct MerchantSearchTests {
    let merchants = CatalogStore().merchants

    @Test func prefixFindsMerchant() {
        let results = MerchantSearch.results(for: "trad", in: merchants)
        #expect(results.first?.id == "trader-joes")
    }

    @Test func ignoresCaseAndApostrophes() {
        #expect(MerchantSearch.results(for: "TRADER JOES", in: merchants).first?.id == "trader-joes")
        #expect(MerchantSearch.results(for: "trader joe's", in: merchants).first?.id == "trader-joes")
    }

    @Test func matchesAliases() {
        #expect(MerchantSearch.results(for: "tjs", in: merchants).first?.id == "trader-joes")
        #expect(MerchantSearch.results(for: "wfm", in: merchants).first?.id == "whole-foods")
    }

    @Test func handlesHyphenatedNames() {
        #expect(MerchantSearch.results(for: "in n out", in: merchants).first?.id == "in-n-out")
        #expect(MerchantSearch.results(for: "innout", in: merchants).first?.id == "in-n-out")
    }

    @Test func matchesLaterWords() {
        let ids = MerchantSearch.results(for: "foods", in: merchants).map(\.id)
        #expect(ids.contains("whole-foods"))
        #expect(ids.contains("nob-hill"))
    }

    @Test func matchesNicknamesAndAbbreviations() {
        #expect(MerchantSearch.results(for: "TJ", in: merchants).first?.id == "trader-joes")
        #expect(MerchantSearch.results(for: "mickey ds", in: merchants).first?.id == "mcdonalds")
        #expect(MerchantSearch.results(for: "Mickey D's", in: merchants).first?.id == "mcdonalds")
        #expect(MerchantSearch.results(for: "hbo", in: merchants).first?.id == "max")
    }

    @Test func toleratesSmallTypos() {
        #expect(MerchantSearch.results(for: "chipolte", in: merchants).first?.id == "chipotle")
        #expect(MerchantSearch.results(for: "starbcks", in: merchants).first?.id == "starbucks")
        #expect(MerchantSearch.results(for: "safewya", in: merchants).first?.id == "safeway")
        #expect(MerchantSearch.results(for: "walgrens", in: merchants).first?.id == "walgreens")
    }

    @Test func exactMatchesRankAboveTypos() {
        #expect(MerchantSearch.results(for: "target", in: merchants).first?.id == "target")
        #expect(MerchantSearch.results(for: "uber", in: merchants).first?.id == "uber")
    }

    @Test func editDistanceCountsChanges() {
        #expect(MerchantSearch.editDistance("kitten", "sitting") == 3)
        #expect(MerchantSearch.editDistance("", "abc") == 3)
        #expect(MerchantSearch.editDistance("same", "same") == 0)
        #expect(MerchantSearch.editDistance("safewya", "safeway") == 1, "A swap of two letters counts as one typo")
    }

    @Test func emptyQueryReturnsNothing() {
        #expect(MerchantSearch.results(for: "   ", in: merchants).isEmpty)
    }

    @Test func unknownMerchantReturnsNothing() {
        #expect(MerchantSearch.results(for: "zzqx corner market", in: merchants).isEmpty)
    }

    @Test func respectsLimit() {
        #expect(MerchantSearch.results(for: "a", in: merchants, limit: 3).count <= 3)
    }

    @Test func normalizeCollapsesPunctuation() {
        #expect(MerchantSearch.normalize("  In-N-Out  Burger! ") == "in n out burger")
        #expect(MerchantSearch.normalize("Café") == "cafe")
    }

    @Test func everyBundledStoreIsFoundByItsNameAndNicknames() throws {
        let stores = try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants").merchants
        let index = MerchantSearch.Index(stores)
        for store in stores {
            for name in [store.name] + store.aliases {
                #expect(index.results(for: name).first?.id == store.id, "\(name) should find \(store.name)")
            }
        }
    }

    @Test func bayWideChainsHaveTheRightCategory() throws {
        let stores = try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants").merchants
        let expected: [(query: String, id: String, category: SpendCategory)] = [
            ("foodsco", "foods-co", .groceries), ("rotten rob", "rotten-robbie", .gas),
            ("petsmrt", "petsmart", .shopping), ("office max", "office-depot", .shopping),
            ("24 hour", "24-hour-fitness", .other), ("canes", "raising-canes", .dining),
            ("jamba juice", "jamba", .dining), ("costco pharmacy", "costco", .warehouseClub),
        ]
        for item in expected {
            let first = MerchantSearch.results(for: item.query, in: stores).first
            #expect(first?.id == item.id, "\(item.query)")
            #expect(first?.category == item.category, "\(item.query)")
        }
    }

    @Test func sanFranciscoAndPeninsulaStoresAreFound() throws {
        let stores = try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants").merchants
        let index = MerchantSearch.Index(stores)
        let expected: [(query: String, id: String, category: SpendCategory)] = [
            ("zuni", "zuni-cafe", .dining), ("arsicalt", "arsicault-bakery", .dining),
            ("piazzas", "piazzas-fine-foods", .groceries), ("cole hardware", "cole-hardware", .homeImprovement),
            ("city lights", "city-lights-books", .shopping), ("sf moma", "sfmoma", .entertainment),
            ("senor sisig", "senor-sisig", .dining), ("evvia", "evvia-estiatorio", .dining),
        ]
        for item in expected {
            let first = index.results(for: item.query).first
            #expect(first?.id == item.id, "\(item.query)")
            #expect(first?.category == item.category, "\(item.query)")
        }
    }

    @Test func eastBayPlacesAndMallChainsAreFound() throws {
        let stores = try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants").merchants
        let index = MerchantSearch.Index(stores)
        let expected: [(query: String, id: String, category: SpendCategory)] = [
            ("h&m", "h-and-m", .shopping), ("zara", "zara", .shopping), ("micheals", "michaels", .shopping),
            ("jc penny", "jcpenney", .departmentStore), ("home goods", "homegoods", .homeImprovement),
            ("fentons", "fentons-creamery", .dining), ("zacharys", "zacharys-chicago-pizza", .dining),
            ("monterey market", "monterey-market", .groceries), ("moes books", "moes-books", .shopping),
            ("oakland zoo", "oakland-zoo", .entertainment),
        ]
        for item in expected {
            let first = index.results(for: item.query).first
            #expect(first?.id == item.id, "\(item.query)")
            #expect(first?.category == item.category, "\(item.query)")
        }
    }

    @Test func southAndNorthBayPlacesAreFound() throws {
        let stores = try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants").merchants
        let index = MerchantSearch.Index(stores)
        let expected: [(query: String, id: String, category: SpendCategory)] = [
            ("la vic", "la-victoria-taqueria", .dining), ("pho hoa", "pho-hoa", .dining),
            ("zanottos", "zanottos-family-market", .groceries), ("tech museum", "the-tech-interactive", .entertainment),
            ("sol food", "sol-food", .dining), ("olivers", "olivers-market", .groceries),
            ("friedmans", "friedmans-home-improvement", .homeImprovement), ("copperfields", "copperfields-books", .shopping),
            ("wine train", "napa-valley-wine-train", .entertainment), ("dutch bros", "dutch-bros-coffee", .dining),
        ]
        for item in expected {
            let first = index.results(for: item.query).first
            #expect(first?.id == item.id, "\(item.query)")
            #expect(first?.category == item.category, "\(item.query)")
        }
    }

    @Test func wellKnownStoresWinTies() throws {
        let stores = try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants").merchants
        let ids = MerchantSearch.results(for: "market", in: stores).map(\.id)
        #expect(ids.contains("whole-foods"))
        #expect(!ids.contains("village-market"))
    }

    /// Freedom Flex's April to June 2027 bonus covers live entertainment, but Chase's page
    /// doesn't confirm movie theaters or attractions, so every one of them must be left out.
    @Test func moviesAndAttractionsDontEarnTheLiveEntertainmentBonus() throws {
        let catalog = CatalogStore()
        let card = try #require(catalog.card(id: "chase-freedom-flex"))
        let period = try #require(card.rotating?.periods.first { $0.id == "2027-q2" })
        let excluded = Set(period.excludedMerchantIDs ?? [])
        let liveGroups: Set<String> = ["Live venue", "Tickets"]
        for merchant in catalog.merchants where merchant.category == .entertainment {
            #expect(excluded.contains(merchant.id) == !liveGroups.contains(merchant.group ?? ""), "\(merchant.id)")
        }
    }
}
