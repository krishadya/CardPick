//
//  PickQuery.swift
//  CardPick
//
//  What the user asked for on the Pick screen. It is used as a navigation value
//  to open the results screen, and can be rebuilt from a history entry.
//

import Foundation
import SwiftData

struct PickQuery: Hashable {
    var merchantID: String?
    /// A merchant name the user typed that isn't in the catalog.
    var customName: String?
    var category: SpendCategory
    var channel: PurchaseChannel
    var amount: Double?
    /// Set when repeating a past search, so that entry moves to the top instead of being duplicated.
    var historyEntryID: PersistentIdentifier?

    static func merchant(_ merchant: Merchant) -> PickQuery {
        PickQuery(merchantID: merchant.id,
                  category: merchant.category,
                  channel: merchant.defaultChannel)
    }

    static func category(_ category: SpendCategory, customName: String? = nil) -> PickQuery {
        PickQuery(customName: customName, category: category, channel: category.defaultChannel)
    }

    static func repeating(_ entry: SearchHistoryEntry) -> PickQuery {
        PickQuery(merchantID: entry.merchantID,
                  customName: entry.customMerchantName,
                  category: entry.category,
                  channel: entry.channel,
                  amount: entry.amount,
                  historyEntryID: entry.persistentModelID)
    }
}

/// Turns the text in the amount field into dollars.
enum AmountParser {
    /// Returns nil for empty, invalid, zero, negative or unrealistically large amounts.
    static func parse(_ text: String, locale: Locale = .current) -> Double? {
        let decimalSeparator = locale.decimalSeparator ?? "."
        let groupingSeparator = locale.groupingSeparator ?? ","

        var cleaned = text
            .replacingOccurrences(of: "$", with: "")
            .trimmingCharacters(in: .whitespaces)
        if decimalSeparator != groupingSeparator {
            cleaned = cleaned.replacingOccurrences(of: groupingSeparator, with: "")
        }
        cleaned = cleaned.replacingOccurrences(of: decimalSeparator, with: ".")

        guard !cleaned.isEmpty,
              cleaned.allSatisfy({ $0.isNumber || $0 == "." }),
              let value = Double(cleaned),
              value > 0,
              value < 1_000_000 else {
            return nil
        }
        return value
    }
}

/// Saves searches to history and keeps only the most recent ones.
enum HistoryStore {
    static func trim(_ context: ModelContext) {
        let descriptor = FetchDescriptor<SearchHistoryEntry>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        guard let entries = try? context.fetch(descriptor), entries.count > SearchHistoryEntry.limit else { return }
        for entry in entries.dropFirst(SearchHistoryEntry.limit) {
            context.delete(entry)
        }
    }

    /// Finds an earlier entry for the same merchant (or the same category when no
    /// merchant was chosen), so searching it again moves it to the top instead of
    /// adding a duplicate.
    static func existingEntry(merchantID: String?, customName: String?, category: SpendCategory,
                              in context: ModelContext) -> SearchHistoryEntry? {
        guard let entries = try? context.fetch(FetchDescriptor<SearchHistoryEntry>()) else { return nil }
        return entries.first { entry in
            if let merchantID { return entry.merchantID == merchantID }
            if let customName { return entry.merchantID == nil && entry.customMerchantName == customName }
            return entry.merchantID == nil && entry.customMerchantName == nil && entry.category == category
        }
    }

    static func save(_ context: ModelContext) {
        do {
            try context.save()
        } catch {
            print("CardPick: could not save history: \(error)")
        }
    }
}
