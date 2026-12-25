//
//  CardGlow.swift
//  CardPick
//
//  Soft light around a card in the card's own colors, as if the card lit up the
//  screen. The color comes from the card art in cards.json, so new cards get
//  their own light without any extra work.
//

import SwiftUI

extension CardArtStyle {
    /// The most vivid color in the art, brightened so it shows on the dark background.
    /// Black and gray cards use their pattern or accent color when that is more vivid.
    var lightColor: RGB {
        func mostVivid(_ hexColors: [String]) -> RGB? {
            hexColors.compactMap(RGB.init(hex:))
                .map { $0.brightened(to: 0.75) }
                .max { $0.vividness < $1.vividness }
        }
        let base = mostVivid(gradient + [glow?.color].compactMap { $0 })
        // The pattern covers more of the card than the accent, so it is tried first.
        let candidates = [base, mostVivid([patternColor]), mostVivid([accentColor].compactMap { $0 })]
        return candidates.compactMap { $0 }.first { $0.vividness >= 0.25 }
            ?? base
            ?? RGB(red: 0.75, green: 0.75, blue: 0.75)
    }
}

struct CardGlow: View {
    let style: CardArtStyle
    var strength = 0.5

    var body: some View {
        let color = Color(style.lightColor)
        // A gradient instead of a blur, which is much cheaper to draw while scrolling.
        EllipticalGradient(stops: [
            .init(color: color.opacity(strength), location: 0),
            .init(color: color.opacity(strength * 0.42), location: 0.45),
            .init(color: color.opacity(0), location: 1),
        ])
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    /// Puts the card's light behind it, reaching a little past its edges.
    func cardGlow(_ style: CardArtStyle, strength: Double = 0.5) -> some View {
        background {
            CardGlow(style: style, strength: strength)
                .scaleEffect(x: 1.45, y: 1.9)
        }
    }
}
