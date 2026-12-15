//
//  WalletActions.swift
//  CardPick
//
//  Adds and removes cards in the user's wallet (SwiftData).
//  Keeping this in one place means every screen changes the wallet the same way.
//

import Foundation
import SwiftData

enum WalletActions {
    static func add(_ cardID: String, existing: [OwnedCard], in context: ModelContext) {
        guard !existing.contains(where: { $0.cardID == cardID }) else { return }
        context.insert(OwnedCard(cardID: cardID))
        save(context)
    }

    static func remove(_ cardID: String, existing: [OwnedCard], in context: ModelContext) {
        for card in existing where card.cardID == cardID {
            context.delete(card)
        }
        save(context)
    }

    /// Makes the wallet contain exactly the selected cards, keeping catalog order for new ones.
    static func sync(selection: Set<String>, catalogOrder: [String], existing: [OwnedCard], in context: ModelContext) {
        for card in existing where !selection.contains(card.cardID) {
            context.delete(card)
        }
        let existingIDs = Set(existing.map(\.cardID))
        let now = Date.now
        for (index, cardID) in catalogOrder.enumerated() where selection.contains(cardID) && !existingIDs.contains(cardID) {
            // Small offsets keep the catalog order when sorting by date added.
            context.insert(OwnedCard(cardID: cardID, addedAt: now.addingTimeInterval(Double(index) * 0.001)))
        }
        save(context)
    }

    /// Saves right away, so changes survive even if the app is closed immediately.
    static func save(_ context: ModelContext) {
        do {
            try context.save()
        } catch {
            // SwiftData also saves automatically, so a failed manual save is not fatal.
            print("CardPick: could not save wallet changes: \(error)")
        }
    }
}
