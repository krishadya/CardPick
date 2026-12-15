//
//  CatalogFiles.swift
//  CardPick
//
//  The top-level shape of the bundled JSON files.
//

import Foundation

struct CardCatalogFile: Codable {
    var catalogVersion: String
    var dataStatus: DataStatus
    /// Explains where the data came from and how reliable it is.
    var notice: String
    var cards: [CardProduct]
}

struct MerchantCatalogFile: Codable {
    var catalogVersion: String
    /// Explains how merchant categories were chosen.
    var notice: String
    var merchants: [Merchant]
}
