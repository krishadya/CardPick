//
//  PrivacyPage.swift
//  CardPick
//
//  The third intro page: exactly what CardPick asks for, and what it never does.
//

import SwiftUI

struct PrivacyPage: View {
    /// True while this page is the one on screen.
    let isActive: Bool

    private struct Fact: Identifiable {
        let title: String
        let answer: String
        let symbolName: String
        var isUsed = false

        var id: String { title }
    }

    private let facts = [
        Fact(title: "Which cards you have", answer: "On this device", symbolName: "checkmark.circle.fill", isUsed: true),
        Fact(title: "Card numbers and CVVs", answer: "Never", symbolName: "xmark.circle.fill"),
        Fact(title: "Bank logins", answer: "Never", symbolName: "xmark.circle.fill"),
        Fact(title: "Your location", answer: "Optional", symbolName: "location.circle.fill"),
    ]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isLocked = false

    var body: some View {
        OnboardingPageLayout(title: "Private by design",
                             message: "No accounts, and it works offline. Rewards shown are estimates.") {
            VStack(spacing: Spacing.xl) {
                WalletPocket(emblem: isLocked ? .lock : .logo)
                    .frame(width: 190, height: 190 * 0.5)
                RowGroup(facts) { fact in
                    row(for: fact)
                }
            }
            .frame(maxWidth: 420)
        }
        .task(id: isActive) {
            guard isActive else { return }
            try? await Task.sleep(for: .seconds(0.35))
            withAnimation(reduceMotion ? nil : Motion.lift) { isLocked = true }
        }
    }

    private func row(for fact: Fact) -> some View {
        // Side by side normally; stacked at accessibility text sizes.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
            : AnyLayout(HStackLayout(spacing: Spacing.m))
        return layout {
            Image(systemName: fact.symbolName)
                .font(.title3)
                .foregroundStyle(fact.isUsed ? Theme.accent : Theme.textSecondary)
                .accessibilityHidden(true)
            Text(fact.title)
                .font(.body.weight(.medium))
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(fact.answer)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(fact.isUsed ? Theme.accent : Theme.textSecondary)
        }
        .padding(.horizontal, Spacing.l)
        .padding(.vertical, Spacing.m)
        .frame(minHeight: 52)
        .accessibilityElement(children: .combine)
    }
}
