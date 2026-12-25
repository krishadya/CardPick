//
//  QuickPickTests.swift
//  CardPickTests
//
//  Checks the answers Siri and the widgets give, and the wallet copy they read.
//

import AppIntents
import Foundation
import Testing
@testable import CardPick

@Suite("Quick answers for Siri and widgets")
struct QuickPickTests {
    private func quickPick(_ ids: String...) -> QuickPick {
        QuickPick(catalog: CatalogStore(),
                  snapshot: WalletSnapshot(cards: ids.map { .init(cardID: $0, settings: .standard) }))
    }

    @Test func answersForAStore() throws {
        let pick = quickPick("costco-anywhere-visa", "capital-one-savor")
        let costco = try #require(pick.catalog.merchant(id: "costco"))
        let answer = QuickPick.spokenAnswer(for: pick.result(for: costco), place: "at Costco")
        #expect(answer == "Use Citi Costco Anywhere Visa at Costco. It earns 2% cash back.")
    }

    @Test func explainsPointValueWhenItDiffersFromTheRate() {
        let answer = QuickPick.spokenAnswer(for: quickPick("amex-gold").result(for: .dining), place: "for dining")
        #expect(answer.contains("4x points, worth about 2.4%"))
    }

    @Test func mentionsConditions() {
        let answer = QuickPick.spokenAnswer(for: quickPick("apple-card").result(for: .dining), place: "for dining")
        #expect(answer.contains("Apple Pay"))
        #expect(!answer.contains(".."))
    }

    @Test func explainsAnEmptyWalletAndUnacceptedCards() throws {
        #expect(QuickPick.spokenAnswer(for: quickPick().result(for: .gas), place: "for gas").contains("wallet is empty"))
        let pick = quickPick("amex-gold")
        let costco = try #require(pick.catalog.merchant(id: "costco"))
        let answer = QuickPick.spokenAnswer(for: pick.result(for: costco), place: "at Costco")
        #expect(answer.hasPrefix("None of your cards work at Costco"))
    }

    @Test func unknownCardsInTheSnapshotAreSkipped() {
        #expect(quickPick("no-longer-in-catalog", "apple-card").wallet.map(\.product.id) == ["apple-card"])
    }

    @Test func snapshotIsSavedAndLoaded() throws {
        let suite = "QuickPickTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(WalletSnapshot.load(from: defaults).cards.isEmpty)
        let settings = CardSettings(selectedChoiceID: "gas", activatedPeriodIDs: ["2026-q4"], hasMembership: false)
        let snapshot = WalletSnapshot(cards: [.init(cardID: "chase-freedom-flex", settings: settings)])
        snapshot.save(to: defaults)
        #expect(WalletSnapshot.load(from: defaults) == snapshot)
    }

    @Test func widgetLinksRoundTrip() {
        for category in SpendCategory.allCases {
            #expect(DeepLink(url: DeepLink.category(category).url) == .category(category))
            #expect(SpendCategory.caseDisplayRepresentations[category] != nil)
        }
        #expect(DeepLink(url: DeepLink.search.url) == .search)
        #expect(DeepLink(url: URL(string: "https://example.com/category/gas")!) == nil)
        #expect(DeepLink(url: URL(string: "cardpick://category/unknown")!) == nil)
    }

    @Test func siriFindsStoresByNickname() async throws {
        let matches = try await MerchantQuery().entities(matching: "TJ")
        #expect(matches.contains { $0.id == "trader-joes" })
    }
}

@Suite("Siri phrases")
struct SiriPhraseTests {
    /// Siri allows about 1,000 phrases: three per spoken store, three per category and one general one.
    @Test func phrasesStayUnderTheLimit() async throws {
        let stores = try await MerchantQuery().suggestedEntities().count
        #expect(stores * 3 + SpendCategory.allCases.count * 3 + 1 <= 1_000)
    }

    @Test func storesPastTheLimitCanStillBeFound() async throws {
        #expect(try await MerchantQuery().entities(matching: "Zuni").first?.id == "zuni-cafe")
    }
}
