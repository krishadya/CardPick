//
//  CardArtView.swift
//  CardPick
//
//  Draws a stylized credit card from a CardArtStyle: gradient, pattern, gloss,
//  chip, contactless symbol, issuer wordmark, product name and network.
//  Everything is drawn in code. No official artwork, logos or card numbers are used.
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

                // Soft gloss so the card reads as a physical object.
                LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0)],
                               startPoint: .topLeading,
                               endPoint: .center)

                if width >= 120 {
                    CardFace(name: name, network: network, style: style, width: width)
                } else {
                    // Thumbnails are too small for text, so only show the chip.
                    CardChipView(finish: style.chip ?? .gold)
                        .frame(width: width * 0.2, height: width * 0.15)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                        .padding(.leading, width * 0.1)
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
                .offset(y: width * 0.04)
            }
        }
    }

    @ViewBuilder
    private var wordmark: some View {
        if !style.issuerWordmark.isEmpty {
            styledText(style.issuerWordmark, style: style.issuerStyle, size: wordmarkSize)
                .foregroundStyle(Color(hex: style.wordmarkColor ?? style.foreground))
                .multilineTextAlignment(wordmarkPosition == .topTrailing ? .trailing : .leading)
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

// MARK: - Network mark

/// The card network written as styled text (no network logos).
struct NetworkMark: View {
    let network: CardNetwork
    let cardWidth: CGFloat

    var body: some View {
        switch network {
        case .visa:
            Text("VISA")
                .font(.system(size: cardWidth * 0.085, weight: .black))
                .italic()
        case .mastercard:
            Text("mastercard")
                .font(.system(size: cardWidth * 0.052, weight: .bold))
        case .amex:
            Text("AMEX")
                .font(.system(size: cardWidth * 0.045, weight: .heavy))
                .tracking(cardWidth * 0.004)
                .padding(.horizontal, cardWidth * 0.015)
                .padding(.vertical, cardWidth * 0.006)
                .overlay(RoundedRectangle(cornerRadius: 2).strokeBorder(lineWidth: max(0.5, cardWidth / 250)))
        case .discover:
            Text("DISCOVER")
                .font(.system(size: cardWidth * 0.05, weight: .heavy))
                .tracking(cardWidth * 0.003)
        }
    }
}
