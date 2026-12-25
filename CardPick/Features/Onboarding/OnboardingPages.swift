//
//  OnboardingPages.swift
//  CardPick
//
//  The three intro pages and the final "You're all set" screen.
//

import SwiftUI

// MARK: - Welcome

struct WelcomePage: View {
    let cards: [CardProduct]

    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer(minLength: Spacing.l)
            CardFanView(cards: cards)
                .frame(height: 230)
            VStack(spacing: Spacing.s) {
                Text("CardPick")
                    .font(.system(size: 44, weight: .heavy))
                    .foregroundStyle(Theme.textPrimary)
                Text("Right card. Every time.")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                Text("Find out which card you already own earns the most, in seconds.")
                    .font(.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Spacing.xl)
            }
            Spacer(minLength: Spacing.l)
        }
        .padding(.horizontal, Spacing.screen)
    }
}

/// Cards fanned out like a hand of playing cards, animating in on appear.
struct CardFanView: View {
    let cards: [CardProduct]
    var cardWidth: CGFloat = 240
    @State private var isFanned = false

    /// Rotation and offset for each card, chosen so the fan stays centered.
    private var layout: [(angle: Double, offset: CGSize)] {
        switch min(cards.count, 3) {
        case 1: return [(0, .zero)]
        case 2: return [(-8, CGSize(width: -18, height: -16)), (6, CGSize(width: 18, height: 12))]
        default: return [(-14, CGSize(width: -26, height: -34)), (-3, CGSize(width: 0, height: -8)), (9, CGSize(width: 24, height: 22))]
        }
    }

    var body: some View {
        ZStack {
            ForEach(Array(cards.prefix(3).enumerated()), id: \.element.id) { index, card in
                CardArtView(name: card.name, network: card.network, style: card.art)
                    .frame(width: cardWidth)
                    .rotationEffect(.degrees(isFanned ? layout[index].angle : 0))
                    .offset(isFanned ? layout[index].offset : .zero)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Stylized credit cards")
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.7).delay(0.15)) {
                isFanned = true
            }
        }
    }
}

// MARK: - How it works

struct HowItWorksPage: View {
    private let steps: [(title: String, detail: String)] = [
        ("Add the cards you own", "Choose from popular US credit cards"),
        ("Search a store or category", "Trader Joe's, gas, dining and more"),
        ("See your best card", "Ranked, with the reason it wins"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            Spacer(minLength: Spacing.l)
            Text("Pick in seconds")
                .font(.largeTitle.bold())
                .foregroundStyle(Theme.textPrimary)

            VStack(spacing: Spacing.m) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(spacing: Spacing.l) {
                        Text("\(index + 1)")
                            .font(.headline)
                            .foregroundStyle(Theme.onAccent)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Theme.accent))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.title)
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text(step.detail)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .surfaceCard()
                    .accessibilityElement(children: .combine)
                    .entrance(index + 1)
                }
            }
            Spacer(minLength: Spacing.l)
        }
        .padding(.horizontal, Spacing.screen)
    }
}

// MARK: - Privacy

struct PrivacyPage: View {
    private let points = [
        "No card numbers or CVVs, ever",
        "No bank logins or accounts",
        "Works offline; location is optional",
        "Rewards shown are estimates",
    ]

    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer(minLength: Spacing.l)
            Image(systemName: "lock.shield")
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 88, height: 88)
                .background(Circle().fill(Theme.surface))
                .overlay(Circle().strokeBorder(Theme.accent.opacity(0.6), lineWidth: 1.5))
                .accessibilityHidden(true)

            VStack(spacing: Spacing.s) {
                Text("Private by design")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text("CardPick only needs to know which cards you have.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: Spacing.s) {
                ForEach(points, id: \.self) { point in
                    HStack(spacing: Spacing.m) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Theme.accent)
                            .accessibilityHidden(true)
                        Text(point)
                            .font(.body.weight(.medium))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer(minLength: 0)
                    }
                    .surfaceCard(padding: Spacing.m)
                }
            }
            Spacer(minLength: Spacing.l)
        }
        .padding(.horizontal, Spacing.screen)
    }
}

// MARK: - All set

struct AllSetView: View {
    let cards: [CardProduct]
    let onContinue: () -> Void
    @State private var appeared = false

    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            Image(systemName: "checkmark")
                .font(.system(size: 40, weight: .bold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: 96, height: 96)
                .background(Circle().fill(Theme.accent))
                .scaleEffect(appeared ? 1 : 0.4)
                .opacity(appeared ? 1 : 0)
                .accessibilityHidden(true)

            VStack(spacing: Spacing.s) {
                Text("You're all set")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if !cards.isEmpty {
                CardFanView(cards: cards, cardWidth: 170)
                    .frame(height: 150)
                    .padding(.top, Spacing.l)
            }
            Spacer()

            Button("Go to Pick", action: onContinue)
                .buttonStyle(.primary)
                .padding(.bottom, Spacing.l)
        }
        .padding(.horizontal, Spacing.screen)
        .sensoryFeedback(.success, trigger: appeared)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                appeared = true
            }
        }
    }

    private var subtitle: String {
        switch cards.count {
        case 0: return "You can add cards any time from Wallet or Explore."
        case 1: return "1 card is in your wallet."
        default: return "\(cards.count) cards are in your wallet."
        }
    }
}
