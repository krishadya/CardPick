//
//  CardArtStyle.swift
//  CardPick
//
//  Describes how a card's stylized artwork looks. Each card in cards.json has
//  one of these, so new cards get their own look without new Swift code.
//

import Foundation

/// The payment network printed on a card. Some merchants only accept certain networks.
enum CardNetwork: String, Codable, CaseIterable, Hashable {
    case visa
    case mastercard
    case amex
    case discover

    var displayName: String {
        switch self {
        case .visa: return "Visa"
        case .mastercard: return "Mastercard"
        case .amex: return "American Express"
        case .discover: return "Discover"
        }
    }
}

struct CardArtStyle: Codable, Hashable {
    /// A decorative pattern drawn on top of the gradient.
    enum Pattern: String, Codable, CaseIterable {
        case none
        case diagonalBands
        case pinstripes
        case concentricCircles
        case waves
        case dots
        case facets
        case brushed
    }

    /// A typography style for the issuer wordmark and product name.
    enum TypeStyle: String, Codable {
        case boldSans
        case lightSans
        case serif
        case wideCaps
    }

    /// Where the product name sits on the card.
    enum NamePlacement: String, Codable {
        case top
        case bottom
    }

    /// Two or three hex colors, drawn top-left to bottom-right.
    var gradient: [String]
    var pattern: Pattern
    var patternColor: String
    var patternOpacity: Double
    /// Hex color for the text printed on the card.
    var foreground: String
    /// The issuer name as text, for example "CHASE". No logos are used.
    var issuerWordmark: String
    var issuerStyle: TypeStyle
    var nameStyle: TypeStyle
    var namePlacement: NamePlacement
}
