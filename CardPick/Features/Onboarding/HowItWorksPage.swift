//
//  HowItWorksPage.swift
//  CardPick
//
//  The second intro page: a small working demo. A store name is typed, the cards
//  are compared, and the winner steps forward.
//

import SwiftUI

struct HowItWorksPage: View {
    let demo: OnboardingDemo
    /// True while this page is the one on screen.
    let isActive: Bool
    /// Width of the winning card. Smaller on short screens such as iPhone SE.
    var cardWidth: CGFloat = 216

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var exampleIndex = 0
    @State private var typedText = ""
    @State private var showsAnswer = false

    private var example: OnboardingDemo.Example? {
        demo.examples.indices.contains(exampleIndex) ? demo.examples[exampleIndex] : nil
    }

    var body: some View {
        OnboardingPageLayout(title: "Pick in seconds",
                             message: "Search a store or tap a category. CardPick compares the cards you own and tells you why one wins.") {
            VStack(spacing: Spacing.l) {
                searchField
                answers
                comparison
            }
            .frame(maxWidth: 420)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenSummary)
        }
        .task(id: isActive) { await play() }
    }

    private var spokenSummary: String {
        guard let first = demo.examples.first else { return "" }
        return "Example: at \(first.merchant.name), use \(first.best.card.fullName). It earns \(first.best.card.rateLabel(forRate: first.best.earnRate))."
    }

    // MARK: - Parts

    private var searchField: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.textSecondary)
            HStack(spacing: 1) {
                Text(typedText)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Capsule()
                    .fill(Theme.accent)
                    .frame(width: 2, height: 20)
                    .opacity(showsAnswer ? 0 : 1)
            }
            Spacer(minLength: 0)
        }
        .font(.body.weight(.medium))
        .padding(.horizontal, Spacing.l)
        .frame(minHeight: 52)
        .groupSurface(isHighlighted: !showsAnswer)
        .animation(Motion.quick, value: showsAnswer)
    }

    /// All answers share one space, so the page never changes height.
    private var answers: some View {
        ZStack(alignment: .top) {
            // Where the answer will land, so the page isn't empty while typing.
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Theme.border, style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
                .aspectRatio(CardArtView.aspectRatio, contentMode: .fit)
                .frame(width: cardWidth)
                .opacity(showsAnswer ? 0 : 1)
            ForEach(demo.examples) { item in
                let isShown = showsAnswer && item.id == example?.id
                DemoAnswerView(recommendation: item.best, isShown: isShown, cardWidth: cardWidth)
                    .opacity(isShown ? 1 : 0)
                    .scaleEffect(isShown || reduceMotion ? 1 : 0.9)
                    .offset(y: isShown || reduceMotion ? 0 : 18)
            }
        }
        .animation(isActive ? Motion.lift : nil, value: showsAnswer)
    }

    private var comparison: some View {
        HStack(alignment: .top, spacing: Spacing.m) {
            ForEach(demo.cards) { card in
                let rate = example?.results.first { $0.card.id == card.id }?.effectivePercent
                let isWinner = showsAnswer && example?.best.card.id == card.id
                VStack(spacing: Spacing.s) {
                    CardArtView(name: card.name, network: card.network, style: card.art, showsShadow: false)
                        .frame(width: 64)
                        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Theme.accent, lineWidth: 2)
                            .padding(-3)
                            .opacity(isWinner ? 1 : 0))
                    Text(showsAnswer ? rate.map(RewardFormat.percent) ?? "" : " ")
                        .font(.subheadline.weight(.bold))
                        .fontDesign(.rounded)
                        .foregroundStyle(isWinner ? Theme.accent : Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .opacity(showsAnswer && !isWinner ? 0.55 : 1)
                .offset(y: isWinner && !reduceMotion ? -4 : 0)
            }
        }
        .animation(Motion.gentle, value: showsAnswer)
    }

    // MARK: - Playing the demo

    /// Runs through the examples twice and then rests on an answer.
    private func play() async {
        guard isActive, !demo.examples.isEmpty else { return }
        guard !reduceMotion else {
            exampleIndex = 0
            typedText = demo.examples[0].merchant.name
            showsAnswer = true
            return
        }
        let order = Array(demo.examples.indices) + Array(demo.examples.indices) + [0]
        do {
            for index in order {
                showsAnswer = false
                typedText = ""
                try await Task.sleep(for: .seconds(0.4))
                exampleIndex = index
                for character in demo.examples[index].merchant.name {
                    typedText.append(character)
                    try await Task.sleep(for: .milliseconds(55))
                }
                try await Task.sleep(for: .seconds(0.3))
                showsAnswer = true
                try await Task.sleep(for: .seconds(2.6))
            }
        } catch {
            // The user moved to another page.
        }
    }
}

/// A small version of the best-card result.
private struct DemoAnswerView: View {
    let recommendation: Recommendation
    let isShown: Bool
    let cardWidth: CGFloat

    var body: some View {
        let card = recommendation.card
        VStack(spacing: Spacing.m) {
            CardArtView(name: card.name, network: card.network, style: card.art)
                .cardShine(isActive: isShown)
                .frame(width: cardWidth)
                .cardGlow(card.art, strength: 0.6)
            VStack(spacing: 2) {
                Text(RewardFormat.percent(recommendation.effectivePercent))
                    .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .foregroundStyle(Theme.accent)
                Text(recommendation.reason)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
            }
        }
    }
}
