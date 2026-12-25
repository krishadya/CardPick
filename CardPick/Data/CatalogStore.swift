//
//  CatalogStore.swift
//  CardPick
//
//  Holds the bundled card and merchant catalogs for the whole app.
//  Views read it from the SwiftUI environment.
//

import Foundation
import Observation

@Observable
final class CatalogStore {
    private(set) var cards: [CardProduct] = []
    private(set) var merchants: [Merchant] = []
    /// The merchants prepared for fast searching.
    private var merchantIndex = MerchantSearch.Index([])
    private(set) var dataStatus: DataStatus = .prototype
    private(set) var dataNotice = ""
    /// Explains how merchant categories were chosen.
    private(set) var merchantNotice = ""
    /// Set when a data file could not be loaded, so the UI can explain the problem.
    private(set) var loadErrorMessage: String?

    /// Loads the catalogs bundled with the app.
    init(bundle: Bundle = .main) {
        do {
            let cardFile = try CatalogLoader.loadBundled(CardCatalogFile.self, named: "cards", in: bundle)
            let merchantFile = try CatalogLoader.loadBundled(MerchantCatalogFile.self, named: "merchants", in: bundle)
            cards = cardFile.cards
            merchants = merchantFile.merchants
            merchantIndex = MerchantSearch.Index(merchants)
            dataStatus = cardFile.dataStatus
            dataNotice = cardFile.notice
            merchantNotice = merchantFile.notice
        } catch {
            loadErrorMessage = error.localizedDescription
        }
    }

    /// Creates a store from in-memory data, for previews and tests.
    init(cards: [CardProduct], merchants: [Merchant], dataStatus: DataStatus = .prototype) {
        self.cards = cards
        self.merchants = merchants
        merchantIndex = MerchantSearch.Index(merchants)
        self.dataStatus = dataStatus
    }

    func card(id: String) -> CardProduct? {
        cards.first { $0.id == id }
    }

    func merchant(id: String) -> Merchant? {
        merchants.first { $0.id == id }
    }

    func searchMerchants(_ query: String, limit: Int = 8) -> [Merchant] {
        merchantIndex.results(for: query, limit: limit)
    }
}
