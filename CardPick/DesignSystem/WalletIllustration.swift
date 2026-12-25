//
//  WalletIllustration.swift
//  CardPick
//
//  A drawn wallet with cards standing in its pocket. One card can rise out of it,
//  which is what CardPick does: it picks the right card from the ones you have.
//  Onboarding and the empty screens use it.
//

import SwiftUI

struct WalletIllustration: View {
    enum Placement {
        /// Pushed down into the pocket and invisible, before they rise.
        case hidden
        /// Standing in the pocket.
        case inside
        /// Above the wallet and invisible, before they drop in.
        case above
    }

    /// Front card first. Up to four are drawn.
    let cards: [CardProduct]
    var raisedCardID: String?
    var placement: Placement = .inside
    var emblem: WalletPocket.Emblem = .logo

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Every size below is a fraction of the wallet's width, so it scales to any screen.
    private enum Size {
        static let pocketHeight = 0.44
        static let cardWidth = 0.86
        /// How much of the front card shows above the pocket, and each card behind it.
        static let firstStrip = 0.13
        static let strip = 0.095
        static let lift = 0.2
        static let totalHeight = 1.1
    }

    /// Slight angles, so the cards look placed by hand.
    private let angles = [0.0, -1.4, 1.1, -0.8]

    private var shownCards: [CardProduct] { Array(cards.prefix(4)) }
    private var raisedCard: CardProduct? { shownCards.first { $0.id == raisedCardID } }

    var body: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width, proxy.size.height / Size.totalHeight)
            ZStack(alignment: .bottom) {
                light(width: width)
                WalletBack()
                    .frame(width: width, height: width * (Size.pocketHeight + 0.05))
                ZStack(alignment: .bottom) {
                    ForEach(Array(shownCards.enumerated().reversed()), id: \.element.id) { index, card in
                        cardView(card, index: index, width: width)
                    }
                }
                .frame(width: width, height: width * Size.totalHeight, alignment: .bottom)
                // Cards moving in or out never show below the wallet.
                .mask {
                    Rectangle()
                        .padding(.horizontal, -width * 0.2)
                        .padding(.top, -width * 0.6)
                        .padding(.bottom, width * 0.05)
                }
                WalletPocket(emblem: emblem)
                    .frame(width: width, height: width * Size.pocketHeight)
            }
            .frame(width: width, height: width * Size.totalHeight, alignment: .bottom)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityHidden(true)
    }

    /// The raised card's light behind the whole wallet.
    private func light(width: CGFloat) -> some View {
        ZStack {
            if let raisedCard {
                CardGlow(style: raisedCard.art, strength: 0.55)
                    .id(raisedCard.id)
                    .transition(.opacity)
            }
        }
        .frame(width: width * 1.4, height: width * 1.05)
        .offset(y: -width * 0.07)
        .animation(.easeInOut(duration: 0.6), value: raisedCardID)
    }

    private func cardView(_ card: CardProduct, index: Int, width: CGFloat) -> some View {
        let isRaised = card.id == raisedCardID
        let raisedIndex = shownCards.firstIndex { $0.id == raisedCardID }
        // The cards behind the picked one move up with it, so they still show.
        let isLifted = raisedIndex.map { index >= $0 } ?? false
        let cardWidth = width * Size.cardWidth
        let cardHeight = cardWidth / CardArtView.aspectRatio
        let visible = Size.firstStrip + Size.strip * Double(index)
        // Distance from the wallet's bottom edge to the card's bottom edge.
        let resting = width * (Size.pocketHeight + visible) - cardHeight
        let offset: CGFloat = switch placement {
        case .hidden: resting - width * visible * 0.8
        case .inside: resting + (isLifted ? width * Size.lift : 0)
        case .above: resting + width * 0.5
        }

        return CardArtView(name: card.name, network: card.network, style: card.art)
            .cardShine(isActive: isRaised)
            .frame(width: cardWidth)
            .scaleEffect(isRaised ? 1.03 : 1 - 0.025 * Double(index))
            // Cards that weren't picked step back into the shade.
            .brightness(raisedCard != nil && !isRaised ? -0.14 : 0)
            .rotationEffect(.degrees(isRaised ? -4 : angles[index]))
            .offset(y: -offset)
            .animation(reduceMotion ? nil : Motion.lift, value: raisedCardID)
            .opacity(placement == .inside ? 1 : 0)
            .animation(reduceMotion ? nil : Motion.lift.delay(dealDelay(index)), value: placement)
    }

    /// Cards go in from the back of the pocket to the front.
    private func dealDelay(_ index: Int) -> Double {
        Double(shownCards.count - 1 - index) * 0.1
    }
}

// MARK: - Parts

/// The front of the wallet: forest green leather with stitching and an emblem.
struct WalletPocket: View {
    enum Emblem: Equatable {
        case logo
        case lock
        case check
    }

    var emblem: Emblem = .logo

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let shape = WalletPocketShape()
            ZStack {
                shape
                    .fill(LinearGradient(colors: [Color(hex: "#22503F"), Theme.surfaceHighlight, Color(hex: "#0E2820")],
                                         startPoint: .top, endPoint: .bottom))
                    .shadow(color: .black.opacity(0.4), radius: width * 0.04, y: -width * 0.012)
                shape
                    .stroke(LinearGradient(colors: [.white.opacity(0.24), .white.opacity(0.04)],
                                           startPoint: .top, endPoint: .bottom), lineWidth: 1)
                shape
                    .stroke(Theme.accent.opacity(0.3),
                            style: StrokeStyle(lineWidth: max(1, width * 0.004), lineCap: .round,
                                               dash: [width * 0.018, width * 0.016]))
                    .padding(width * 0.028)
                emblemView(size: width * 0.2)
                    .offset(y: width * 0.03)
            }
        }
        .accessibilityHidden(true)
    }

    private func emblemView(size: CGFloat) -> some View {
        ZStack {
            switch emblem {
            case .logo:
                BrandMark(size: size)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            case .lock:
                Image(systemName: "lock.fill")
                    .font(.system(size: size * 0.62, weight: .bold))
                    .foregroundStyle(Theme.accent)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            case .check:
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.46, weight: .heavy))
                    .foregroundStyle(Theme.onAccent)
                    .frame(width: size, height: size)
                    .background(Circle().fill(Theme.accent))
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            }
        }
    }
}

/// The inside back of the wallet, visible at the edges behind the cards.
private struct WalletBack: View {
    var body: some View {
        GeometryReader { proxy in
            RoundedRectangle(cornerRadius: proxy.size.width * 0.075, style: .continuous)
                .fill(Color(hex: "#0B1F19"))
                .overlay(RoundedRectangle(cornerRadius: proxy.size.width * 0.075, style: .continuous)
                    .strokeBorder(.white.opacity(0.07), lineWidth: 1))
        }
    }
}

/// A rounded rectangle with a thumb notch in the middle of its top edge.
struct WalletPocketShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width * 0.075, rect.height / 2)
        let notch = CGSize(width: rect.width * 0.3, height: rect.width * 0.055)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + radius, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX - notch.width / 2, y: rect.minY))
        path.addCurve(to: CGPoint(x: rect.midX, y: rect.minY + notch.height),
                      control1: CGPoint(x: rect.midX - notch.width * 0.28, y: rect.minY),
                      control2: CGPoint(x: rect.midX - notch.width * 0.26, y: rect.minY + notch.height))
        path.addCurve(to: CGPoint(x: rect.midX + notch.width / 2, y: rect.minY),
                      control1: CGPoint(x: rect.midX + notch.width * 0.26, y: rect.minY + notch.height),
                      control2: CGPoint(x: rect.midX + notch.width * 0.28, y: rect.minY))
        let corners = [CGPoint(x: rect.maxX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.maxY),
                       CGPoint(x: rect.minX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.minY)]
        for (index, corner) in corners.enumerated() {
            path.addArc(tangent1End: corner, tangent2End: corners[(index + 1) % corners.count], radius: radius)
        }
        path.closeSubpath()
        return path
    }
}

#Preview {
    let cards = CatalogStore().cards
    return WalletIllustration(cards: Array(cards.prefix(4)), raisedCardID: cards[1].id)
        .padding(40)
        .screenBackground()
}
