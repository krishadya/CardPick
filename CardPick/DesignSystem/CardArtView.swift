//
//  CardArtView.swift
//  CardPick
//
//  Draws a stylized credit card from a CardArtStyle: gradient, pattern, gloss,
//  chip, contactless symbol, issuer wordmark, product name and network mark.
//  Everything is drawn in code. No official artwork, issuer logos or card numbers are used.
//

import SwiftUI

struct CardArtView: View {
    let name: String
    let network: CardNetwork
    let style: CardArtStyle
    var showsShadow = true

    /// The real ID-1 card ratio (85.6 mm × 53.98 mm).
    static let aspectRatio: CGFloat = 1.586

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let shape = RoundedRectangle(cornerRadius: width * 0.055, style: .continuous)
            let isVertical = style.gradientDirection == .vertical

            ZStack {
                shape.fill(
                    LinearGradient(colors: style.gradient.map { Color(hex: $0) },
                                   startPoint: isVertical ? .top : .topLeading,
                                   endPoint: isVertical ? .bottom : .bottomTrailing)
                )

                if let glow = style.glow {
                    RadialGradient(colors: [Color(hex: glow.color).opacity(glow.opacity), .clear],
                                   center: UnitPoint(x: glow.x, y: glow.y),
                                   startRadius: 0,
                                   endRadius: width * glow.radius)
                }

                CardPatternView(pattern: style.pattern,
                                color: Color(hex: style.patternColor),
                                accent: style.accentColor.map { Color(hex: $0) })
                    .opacity(style.patternOpacity)

                CardFinishView(finish: style.finish ?? .gloss)

                if width >= 120 {
                    CardFace(name: name, network: network, style: style, width: width)
                } else {
                    // Thumbnails are too small for text, so only show the chip and network.
                    CardChipView(finish: style.chip ?? .gold)
                        .frame(width: width * 0.2, height: width * 0.15)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                        .padding(.leading, width * 0.1)
                    if style.showsNetwork ?? true, network != .discover {
                        NetworkMark(network: network, cardWidth: width * 1.7)
                            .foregroundStyle(Color(hex: style.foreground))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .padding(width * 0.08)
                    }
                }
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(.white.opacity(0.16), lineWidth: max(0.5, width / 300)))
        }
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
        .shadow(color: .black.opacity(showsShadow ? 0.35 : 0), radius: 12, x: 0, y: 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name) card")
    }
}

// MARK: - Card face (text and printed elements)

/// Lays out the printed elements the way the real card does: wordmark, product
/// name, chip and network, each placed according to the card's style.
private struct CardFace: View {
    let name: String
    let network: CardNetwork
    let style: CardArtStyle
    let width: CGFloat

    private var wordmarkPosition: CardArtStyle.WordmarkPosition { style.wordmarkPosition ?? .topLeading }
    private var placement: CardArtStyle.NamePlacement { style.namePlacement }
    private var nameSize: CGFloat { width * 0.062 * (style.nameScale ?? 1) }
    private var wordmarkSize: CGFloat { width * 0.05 * (style.wordmarkScale ?? 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top row: whatever sits at the top leading and top trailing corners.
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: width * 0.012) {
                    if wordmarkPosition == .topLeading { wordmark }
                    if placement == .top { nameBlock(alignment: .leading) }
                }
                Spacer(minLength: width * 0.04)
                VStack(alignment: .trailing, spacing: width * 0.012) {
                    if wordmarkPosition == .topTrailing { wordmark }
                    if placement == .topTrailing { nameBlock(alignment: .trailing) }
                }
            }

            Spacer(minLength: 0)

            HStack(spacing: width * 0.03) {
                CardChipView(finish: style.chip ?? .gold)
                    .frame(width: width * 0.13, height: width * 0.1)
                Image(systemName: "wave.3.right")
                    .font(.system(size: width * 0.05, weight: .semibold))
                    .opacity(0.8)
            }
            if placement == .belowChip {
                nameBlock(alignment: .leading)
                    .padding(.top, width * 0.04)
            }

            Spacer(minLength: 0)

            HStack(alignment: .bottom) {
                if placement == .bottom { nameBlock(alignment: .leading) }
                Spacer(minLength: width * 0.04)
                if style.showsNetwork ?? true {
                    NetworkMark(network: network, cardWidth: width)
                }
            }
            .frame(minHeight: width * 0.07)
        }
        .foregroundStyle(Color(hex: style.foreground))
        .padding(width * 0.065)
        .overlay {
            if wordmarkPosition == .center {
                HStack(alignment: .firstTextBaseline, spacing: width * 0.03) {
                    wordmark
                    if placement == .afterWordmark {
                        nameBlock(alignment: .leading)
                    }
                }
                .foregroundStyle(Color(hex: style.foreground))
                // Below the chip and contactless symbol; larger wordmarks need more room.
                .offset(y: width * (0.045 + 0.025 * (style.wordmarkScale ?? 1)))
            }
        }
    }

    @ViewBuilder
    private var wordmark: some View {
        if !style.issuerWordmark.isEmpty {
            wordmarkText
                .foregroundStyle(Color(hex: style.wordmarkColor ?? style.foreground))
                .multilineTextAlignment(wordmarkPosition == .topTrailing ? .trailing : .leading)
        }
    }

    /// On metal, a thin edge makes text look engraved: light under dark text, dark under light text.
    private var engravingColor: Color {
        guard style.finish == .metal else { return .clear }
        let isLightText = (RGB(hex: style.foreground)?.brightness ?? 0) > 0.6
        return isLightText ? .black.opacity(0.4) : .white.opacity(0.75)
    }

    @ViewBuilder
    private var wordmarkText: some View {
        if let dot = style.wordmarkDotColor {
            DottedWordmark(text: style.issuerWordmark, dotColor: Color(hex: dot),
                           font: style.issuerStyle.font(size: wordmarkSize), size: wordmarkSize)
        } else {
            styledText(style.issuerWordmark, style: style.issuerStyle, size: wordmarkSize)
        }
    }

    /// The product name, with an optional second line (for example "UNLIMITED").
    private func nameBlock(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            styledText(style.printedName ?? name, style: style.nameStyle, size: nameSize)
            if let subtitle = style.printedSubtitle {
                styledText(subtitle, style: style.nameStyle == .boldItalic ? .spacedCaps : style.nameStyle,
                           size: nameSize * 0.62)
                    .foregroundStyle(Color(hex: style.accentColor ?? style.foreground))
            }
        }
    }

    private func styledText(_ text: String, style: CardArtStyle.TypeStyle, size: CGFloat) -> some View {
        Text(text)
            .font(style.font(size: size))
            .tracking(style.trackingFactor * size)
            .lineLimit(2)
            .minimumScaleFactor(0.6)
            .fixedSize(horizontal: false, vertical: true)
            .shadow(color: engravingColor, radius: 0, x: width * 0.002, y: width * 0.003)
    }
}

extension CardArtStyle.TypeStyle {
    func font(size: CGFloat) -> Font {
        switch self {
        case .boldSans: return .system(size: size, weight: .bold)
        case .lightSans: return .system(size: size, weight: .light)
        case .serif: return .system(size: size, weight: .semibold, design: .serif)
        case .wideCaps: return .system(size: size * 0.9, weight: .heavy)
        case .spacedCaps: return .system(size: size * 0.9, weight: .regular)
        case .condensedCaps: return .system(size: size, weight: .black).width(.condensed)
        case .boldItalic: return .system(size: size * 1.15, weight: .bold).italic()
        }
    }

    var trackingFactor: CGFloat {
        switch self {
        case .wideCaps: return 0.22
        case .spacedCaps: return 0.3
        case .lightSans: return 0.04
        case .condensedCaps: return 0.01
        case .boldItalic: return -0.01
        default: return 0.02
        }
    }
}

// MARK: - Chip

/// A drawn EMV chip with a gold or silver finish.
struct CardChipView: View {
    var finish: CardArtStyle.ChipFinish = .gold

    private var colors: [Color] {
        switch finish {
        case .gold: return [Color(hex: "#F3E2A4"), Color(hex: "#C9A54E"), Color(hex: "#E9D18C")]
        case .silver: return [Color(hex: "#F1F3F5"), Color(hex: "#A9B0B8"), Color(hex: "#DDE1E5")]
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            RoundedRectangle(cornerRadius: w * 0.18, style: .continuous)
                .fill(LinearGradient(colors: colors,
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
                .overlay(
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: h * 0.34))
                        path.addLine(to: CGPoint(x: w * 0.36, y: h * 0.34))
                        path.move(to: CGPoint(x: 0, y: h * 0.66))
                        path.addLine(to: CGPoint(x: w * 0.36, y: h * 0.66))
                        path.move(to: CGPoint(x: w * 0.64, y: h * 0.34))
                        path.addLine(to: CGPoint(x: w, y: h * 0.34))
                        path.move(to: CGPoint(x: w * 0.64, y: h * 0.66))
                        path.addLine(to: CGPoint(x: w, y: h * 0.66))
                        path.addRoundedRect(in: CGRect(x: w * 0.36, y: h * 0.2, width: w * 0.28, height: h * 0.6),
                                            cornerSize: CGSize(width: w * 0.06, height: w * 0.06))
                    }
                    .stroke(Color.black.opacity(0.28), lineWidth: max(0.5, w * 0.025))
                )
        }
    }
}

// MARK: - Surface

/// The light on a card's surface, which makes plastic and metal look different.
private struct CardFinishView: View {
    let finish: CardArtStyle.Finish

    var body: some View {
        switch finish {
        case .matte:
            LinearGradient(colors: [.white.opacity(0.12), .clear], startPoint: .top, endPoint: .center)
        case .gloss:
            // The reflection stops at a hard edge, as on smooth plastic.
            LinearGradient(stops: [
                .init(color: .white.opacity(0.17), location: 0),
                .init(color: .white.opacity(0.04), location: 0.42),
                .init(color: .clear, location: 0.425),
                .init(color: .black.opacity(0.14), location: 1),
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .metal:
            // Alternating bands of light and shade, as on brushed metal.
            LinearGradient(stops: [
                .init(color: .white.opacity(0.4), location: 0),
                .init(color: .black.opacity(0.1), location: 0.27),
                .init(color: .white.opacity(0.42), location: 0.5),
                .init(color: .black.opacity(0.1), location: 0.74),
                .init(color: .white.opacity(0.2), location: 1),
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

// MARK: - Network mark

/// The card network's mark, drawn in code. The marks are trademarks of their
/// owners and are used only to show which network a card belongs to.
struct NetworkMark: View {
    let network: CardNetwork
    let cardWidth: CGFloat

    var body: some View {
        switch network {
        case .visa:
            Text("VISA")
                .font(.system(size: cardWidth * 0.1, weight: .black))
                .italic()
                .tracking(-cardWidth * 0.003)
        case .mastercard:
            MastercardMark(diameter: cardWidth * 0.115)
        case .amex:
            Text("AMEX")
                .font(.system(size: cardWidth * 0.045, weight: .heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, cardWidth * 0.018)
                .padding(.vertical, cardWidth * 0.02)
                .background(Color(hex: "#016FD0"), in: RoundedRectangle(cornerRadius: cardWidth * 0.01))
        case .discover:
            DottedWordmark(text: "DISCOVER", dotColor: Color(hex: "#F47216"),
                           font: .system(size: cardWidth * 0.055, weight: .bold), size: cardWidth * 0.055)
        }
    }
}

/// Two overlapping circles with a third color where they meet.
private struct MastercardMark: View {
    let diameter: CGFloat

    var body: some View {
        let shift = diameter * 0.62
        ZStack(alignment: .leading) {
            circle("#EB001B")
            circle("#F79E1B").offset(x: shift)
            // The right circle again, cut to the part that covers the left one.
            circle("#FF5F00").offset(x: shift).mask(alignment: .leading) { circle("#000000") }
        }
        .frame(width: diameter + shift, height: diameter, alignment: .leading)
    }

    private func circle(_ hex: String) -> some View {
        Circle().fill(Color(hex: hex)).frame(width: diameter, height: diameter)
    }
}

/// A wordmark whose first "O" is a colored dot, like "DISCOVER".
private struct DottedWordmark: View {
    let text: String
    let dotColor: Color
    let font: Font
    let size: CGFloat

    var body: some View {
        let parts = text.split(separator: "O", maxSplits: 1, omittingEmptySubsequences: false)
        HStack(spacing: size * 0.04) {
            Text(parts[0])
            if parts.count > 1 {
                Circle().fill(dotColor).frame(width: size * 0.76, height: size * 0.76)
                Text(parts[1])
            }
        }
        .font(font)
        .lineLimit(1)
        .fixedSize()
    }
}
