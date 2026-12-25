//
//  MerchantEntity.swift
//  CardPick
//
//  Describes a store to Siri and Shortcuts, and finds stores by name with the
//  same forgiving search the Pick screen uses.
//

import AppIntents

struct MerchantEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Store"
    static let defaultQuery = MerchantQuery()

    let id: String
    let name: String
    let categoryName: String

    init(_ merchant: Merchant) {
        id = merchant.id
        name = merchant.name
        categoryName = merchant.category.displayName
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(categoryName)")
    }
}

struct MerchantQuery: EntityStringQuery {
    private var catalog: CatalogStore { QuickPick.bundledCatalog }

    func entities(for identifiers: [String]) async throws -> [MerchantEntity] {
        identifiers.compactMap { catalog.merchant(id: $0) }.map(MerchantEntity.init)
    }

    func entities(matching string: String) async throws -> [MerchantEntity] {
        catalog.searchMerchants(string).map(MerchantEntity.init)
    }

    /// The stores Siri recognizes by name in a spoken phrase.
    func suggestedEntities() async throws -> [MerchantEntity] {
        catalog.merchants.map(MerchantEntity.init)
    }
}
