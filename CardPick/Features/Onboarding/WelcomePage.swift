//
//  WelcomePage.swift
//  CardPick
//
//  The first intro page. Cards rise into a wallet, and then the wallet hands over
//  one card after another: the app's idea without any words.
//

import SwiftUI

struct WelcomePage: View {
    let cards: [CardProduct]
    /// True while this page is the one on screen.
    let isActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var placement: WalletIllustration.Placement = .hidden
    @State private var raisedCardID: String?

    var body: some View {
        OnboardingPageLayout(title: "CardPick",
                             tagline: "Right card. Every time.",
                             message: "Find out which card you already own earns the most, in seconds.") {
            WalletIllustration(cards: cards, raisedCardID: raisedCardID, placement: placement)
                .frame(minHeight: 230, idealHeight: 320, maxHeight: 540)
        }
        .task(id: isActive) { await play() }
    }

    /// Picks each card twice and then rests, so nothing moves forever.
    private func play() async {
        guard isActive, !cards.isEmpty else { return }
        placement = .inside
        guard !reduceMotion else {
            raisedCardID = cards.last?.id
            return
        }
        do {
            try await Task.sleep(for: .seconds(0.9))
            for card in cards.reversed() + cards.reversed() + cards.suffix(1) {
                raisedCardID = card.id
                try await Task.sleep(for: .seconds(2.2))
            }
        } catch {
            // The user moved to another page. The current card stays as it is.
        }
    }
}
