//
//  AllSetView.swift
//  CardPick
//
//  The end of onboarding: the chosen cards drop into the wallet and it's ready to use.
//

import SwiftUI

struct AllSetView: View {
    let cards: [CardProduct]
    let onContinue: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var placement: WalletIllustration.Placement = .above
    @State private var isDone = false

    var body: some View {
        VStack(spacing: Spacing.xl) {
            VStack(spacing: Spacing.xl) {
                WalletIllustration(cards: cards, placement: placement, emblem: isDone ? .check : .logo)
                    .frame(minHeight: 230, idealHeight: 320, maxHeight: 400)
                VStack(spacing: Spacing.s) {
                    Text("You're all set")
                        .font(.largeTitle.weight(.heavy))
                        .foregroundStyle(Theme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(subtitle)
                        .font(.body)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .entrance(2)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .scrollsWhenNeeded()

            Button("Go to Pick", action: onContinue)
                .buttonStyle(.primary)
                .padding(.bottom, Spacing.l)
        }
        .screenMargins()
        .sensoryFeedback(.success, trigger: isDone)
        .task { await finish() }
    }

    private func finish() async {
        if !reduceMotion { try? await Task.sleep(for: .seconds(0.35)) }
        placement = .inside
        // The check mark lands together with the last card.
        if !reduceMotion { try? await Task.sleep(for: .seconds(0.35 + 0.1 * Double(min(cards.count, 4)))) }
        withAnimation(reduceMotion ? nil : Motion.lift) { isDone = true }
    }

    private var subtitle: String {
        switch cards.count {
        case 0: return "You can add cards any time from Wallet or Explore."
        case 1: return "1 card is in your wallet. Search a store to see what it earns."
        default: return "\(cards.count) cards are in your wallet. Search a store to see which one wins."
        }
    }
}
