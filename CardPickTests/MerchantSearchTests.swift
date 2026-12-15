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
        #expect(MerchantSearch.results(for: "foods", in: merchants).first?.id == "whole-foods")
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
}
