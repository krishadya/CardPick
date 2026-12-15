//
//  HistoryStoreTests.swift
//  CardPickTests
//
//  Checks that history keeps one entry per search and only the latest 25.
//

import Foundation
import SwiftData
import Testing
@testable import CardPick

@Suite("Search history")
@MainActor
struct HistoryStoreTests {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(for: OwnedCard.self, SearchHistoryEntry.self,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    private func add(merchantID: String? = nil, customName: String? = nil, category: SpendCategory,
                     at date: Date = .now) {
        let entry = SearchHistoryEntry(merchantID: merchantID, customMerchantName: customName,
                                       title: customName ?? merchantID ?? category.displayName,
                                       category: category, channel: .inStore, amount: nil, bestCardID: nil)
        entry.createdAt = date
        context.insert(entry)
    }

    @Test func findsTheSameMerchantSearch() {
        add(merchantID: "target", category: .superstore)
        add(category: .dining)
        #expect(HistoryStore.existingEntry(merchantID: "target", customName: nil, category: .superstore, in: context) != nil)
        #expect(HistoryStore.existingEntry(merchantID: "costco", customName: nil, category: .warehouseClub, in: context) == nil)
    }

    @Test func categorySearchesMatchOnlyCategorySearches() {
        add(merchantID: "chipotle", category: .dining)
        #expect(HistoryStore.existingEntry(merchantID: nil, customName: nil, category: .dining, in: context) == nil)
        add(category: .dining)
        #expect(HistoryStore.existingEntry(merchantID: nil, customName: nil, category: .dining, in: context)?.merchantID == nil)
        #expect(HistoryStore.existingEntry(merchantID: nil, customName: nil, category: .gas, in: context) == nil)
    }

    @Test func unknownMerchantsMatchByName() {
        add(customName: "Corner Deli", category: .dining)
        #expect(HistoryStore.existingEntry(merchantID: nil, customName: "Corner Deli", category: .dining, in: context) != nil)
        #expect(HistoryStore.existingEntry(merchantID: nil, customName: "Other Deli", category: .dining, in: context) == nil)
    }

    @Test func trimKeepsTheMostRecent25() throws {
        for index in 0..<30 {
            add(customName: "Store \(index)", category: .other, at: Date(timeIntervalSince1970: Double(index)))
        }
        HistoryStore.trim(context)
        let remaining = try context.fetch(FetchDescriptor<SearchHistoryEntry>())
        #expect(remaining.count == 25)
        #expect(!remaining.contains { $0.customMerchantName == "Store 0" })
        #expect(remaining.contains { $0.customMerchantName == "Store 29" })
    }
}
