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

            ZStack {
                shape.fill(
                    LinearGradient(colors: style.gradient.map { Color(hex: $0) },
                                   startPoint: .topLeading,
                                   endPoint: .bottomTrailing)
                )

                CardPatternView(pattern: style.pattern, color: Color(hex: style.patternColor))
                    .opacity(style.patternOpacity)

                // Soft gloss so the card reads as a physical object.
                LinearGradient(colors: [.white.opacity(0.20), .white.opacity(0)],
                               startPoint: .topLeading,
                               endPoint: .center)

                if width >= 120 {
                    CardFace(name: name, network: network, style: style, width: width)
                } else {
                    // Thumbnails are too small for text, so only show the chip.
                    CardChipView()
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

private struct CardFace: View {
    let name: String
    let network: CardNetwork
    let style: CardArtStyle
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: width * 0.015) {
                    styledText(style.issuerWordmark, style: style.issuerStyle, size: width * 0.05)
                    if style.namePlacement == .top {
                        styledText(name, style: style.nameStyle, size: width * 0.062)
                    }
                }
                Spacer(minLength: width * 0.04)
                Image(systemName: "wave.3.right")
                    .font(.system(size: width * 0.055, weight: .semibold))
                    .opacity(0.85)
            }

            Spacer(minLength: 0)
            CardChipView()
                .frame(width: width * 0.135, height: width * 0.105)
            Spacer(minLength: 0)

            HStack(alignment: .bottom) {
                if style.namePlacement == .bottom {
                    styledText(name, style: style.nameStyle, size: width * 0.062)
                }
                Spacer(minLength: width * 0.04)
                NetworkMark(network: network, cardWidth: width)
            }
        }
        .foregroundStyle(Color(hex: style.foreground))
        .padding(width * 0.065)
    }

    private func styledText(_ text: String, style: CardArtStyle.TypeStyle, size: CGFloat) -> some View {
        Text(text)
            .font(style.font(size: size))
            .tracking(style.trackingFactor * size)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}

extension CardArtStyle.TypeStyle {
    func font(size: CGFloat) -> Font {
        switch self {
        case .boldSans: return .system(size: size, weight: .bold)
        case .lightSans: return .system(size: size, weight: .light)
        case .serif: return .system(size: size, weight: .semibold, design: .serif)
        case .wideCaps: return .system(size: size * 0.9, weight: .heavy)
        }
    }

    var trackingFactor: CGFloat {
        switch self {
        case .wideCaps: return 0.22
        case .lightSans: return 0.04
        default: return 0.02
        }
    }
}

// MARK: - Chip

/// A drawn EMV chip with a gold finish.
struct CardChipView: View {
    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            RoundedRectangle(cornerRadius: w * 0.18, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: "#F3E2A4"), Color(hex: "#C9A54E"), Color(hex: "#E9D18C")],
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
