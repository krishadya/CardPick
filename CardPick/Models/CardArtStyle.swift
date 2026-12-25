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
        /// Many thin horizontal lines, like brushed metal.
        case brushed
        /// One bright curved streak of light (Chase Freedom Unlimited).
        case lightStreak
        /// Thin crossing lines of light (Chase Sapphire Preferred).
        case crossingLines
        /// Broad, soft curved bands (Bank of America).
        case sweepingBands
        /// A diagonal color sweep with a thin accent line (Wells Fargo Active Cash).
        case diagonalSweep
        /// Fine flowing guilloche lines with accent marks on the edge (Costco Anywhere Visa).
        case guilloche
        /// Two soft layered waves rising from the bottom (Capital One Savor).
        case waves
        /// Large overlapping circles of light (Citi Double Cash).
        case orbs
    }

    /// The card's surface, which decides how light falls on it.
    enum Finish: String, Codable {
        case matte
        /// Smooth plastic with a sharp-edged reflection. The default.
        case gloss
        /// Brushed metal with bands of light and engraved text.
        case metal
    }

    /// A typography style for the issuer wordmark and product name.
    enum TypeStyle: String, Codable {
        case boldSans
        case lightSans
        case serif
        case wideCaps
        /// Spaced-out light capitals, like "QUICKSILVER".
        case spacedCaps
        /// Heavy condensed capitals, like "AMERICAN EXPRESS".
        case condensedCaps
        /// Bold italic lowercase, like "freedom".
        case boldItalic
    }

    /// Where the product name sits on the card.
    enum NamePlacement: String, Codable {
        case top
        case topTrailing
        case belowChip
        case bottom
        /// On the same line as a centered wordmark (for example "DISCOVER it").
        case afterWordmark
        /// Not printed on the front, like many real cards.
        case hidden
    }

    /// Where the issuer wordmark sits on the card.
    enum WordmarkPosition: String, Codable {
        case topLeading
        case topTrailing
        case center
    }

    enum GradientDirection: String, Codable {
        case diagonal
        case vertical
    }

    enum ChipFinish: String, Codable {
        case gold
        case silver
    }

    /// A soft radial highlight, given as a color and a position from 0 to 1.
    struct Glow: Codable, Hashable {
        var color: String
        var x: Double
        var y: Double
        var radius: Double
        var opacity: Double
    }

    /// Two or three hex colors, drawn top-left to bottom-right (or top to bottom).
    var gradient: [String]
    var pattern: Pattern
    var patternColor: String
    var patternOpacity: Double
    /// Hex color for the text printed on the card.
    var foreground: String
    /// The issuer name as text, for example "CHASE". No issuer logos are used.
    var issuerWordmark: String
    var issuerStyle: TypeStyle
    var nameStyle: TypeStyle
    var namePlacement: NamePlacement

    // Optional details. Each has a sensible default so simple cards stay short in JSON.

    var gradientDirection: GradientDirection?
    var glow: Glow?
    /// A second color for patterns, subtitles or edge marks.
    var accentColor: String?
    var wordmarkPosition: WordmarkPosition?
    var wordmarkColor: String?
    /// Size of the wordmark relative to the default.
    var wordmarkScale: Double?
    /// The product name as printed on the card, when it differs from the app's name
    /// (for example "freedom" with "UNLIMITED" underneath).
    var printedName: String?
    var printedSubtitle: String?
    var nameScale: Double?
    var chip: ChipFinish?
    /// False when the wordmark already names the network, like American Express.
    var showsNetwork: Bool?
    var finish: Finish?
    /// Replaces the first "O" of the wordmark with a dot in this color.
    var wordmarkDotColor: String?
}
