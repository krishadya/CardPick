//
//  OnboardingView.swift
//  CardPick
//
//  First-launch flow: three intro pages, choose your cards, a quick setup for
//  cards with special rules (only when needed), then a confirmation.
//

import SwiftData
import SwiftUI

struct OnboardingView: View {
    /// Called when the user finishes onboarding.
    let onFinish: () -> Void

    private enum Stage {
        case intro
        case selectCards
        case quickSetup
        case allSet
    }

    @Environment(CatalogStore.self) private var catalog
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \OwnedCard.addedAt) private var ownedCards: [OwnedCard]

    @State private var stage: Stage = .intro
    @State private var page = 0
    @State private var selection: Set<String> = []

    private let pageCount = 3

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            switch stage {
            case .intro:
                intro
                    .transition(.asymmetric(insertion: .opacity, removal: .move(edge: .leading).combined(with: .opacity)))
            case .selectCards:
                selectCards
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            case .quickSetup:
                quickSetup
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            case .allSet:
                AllSetView(cards: selectedCards, onContinue: onFinish)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        // Keeps onboarding at a comfortable width on iPad.
        .frame(maxWidth: Layout.onboardingWidth)
        .frame(maxWidth: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .animation(.spring(response: 0.45, dampingFraction: 0.88), value: stage)
        .onAppear {
            // If onboarding is shown again later, start from the current wallet.
            selection = Set(ownedCards.map(\.cardID))
        }
    }

    // MARK: - Intro pages

    private var intro: some View {
        VStack(spacing: Spacing.xl) {
            TabView(selection: $page) {
                WelcomePage(cards: Array(catalog.cards.prefix(3))).scrollsWhenNeeded().tag(0)
                HowItWorksPage().scrollsWhenNeeded().tag(1)
                PrivacyPage().scrollsWhenNeeded().tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            PageDots(count: pageCount, current: page)

            Button(page == 0 ? "Get started" : page < pageCount - 1 ? "Next" : "Choose my cards") {
                if page < pageCount - 1 {
                    withAnimation { page += 1 }
                } else {
                    stage = .selectCards
                }
            }
            .buttonStyle(.primary)
            .padding(.horizontal, Spacing.screen)
            .padding(.bottom, Spacing.l)
        }
        .sensoryFeedback(.selection, trigger: page)
    }

    // MARK: - Card selection

    private var selectCards: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            Button {
                stage = .intro
            } label: {
                Label("Back", systemImage: "chevron.left")
                    .font(.body.weight(.semibold))
            }
            .foregroundStyle(Theme.accent)

            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Which cards do you have?")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text("Select every card you own. Only the card type is saved, never card numbers.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }

            CardSelectionList(cards: catalog.cards, selection: $selection)

            VStack(spacing: Spacing.s) {
                Button(selection.isEmpty ? "Select your cards" : "Continue · \(selection.count) selected") {
                    saveSelection()
                }
                .buttonStyle(.primary)
                .disabled(selection.isEmpty)

                Button("Skip for now") {
                    saveSelection()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
                .frame(minHeight: 36)
            }
        }
        .padding(.horizontal, Spacing.screen)
        .padding(.top, Spacing.s)
    }

    private var selectedCards: [CardProduct] {
        catalog.cards.filter { selection.contains($0.id) }
    }

    private func saveSelection() {
        WalletActions.sync(selection: selection,
                           catalogOrder: catalog.cards.map(\.id),
                           existing: ownedCards,
                           in: modelContext)
        stage = selectedCards.contains(where: \.hasSettings) ? .quickSetup : .allSet
    }

    // MARK: - Quick setup

    /// Selected cards whose rewards depend on a setting, paired with the saved wallet entry.
    private var cardsNeedingSetup: [(card: CardProduct, owned: OwnedCard)] {
        selectedCards.filter(\.hasSettings).compactMap { card in
            ownedCards.first { $0.cardID == card.id }.map { (card, $0) }
        }
    }

    private var quickSetup: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            Button {
                stage = .selectCards
            } label: {
                Label("Back", systemImage: "chevron.left")
                    .font(.body.weight(.semibold))
            }
            .foregroundStyle(Theme.accent)

            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Quick setup")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text("These cards earn differently depending on your choices. You can change this later in Wallet.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }

            ScrollView {
                VStack(spacing: Spacing.l) {
                    ForEach(cardsNeedingSetup, id: \.card.id) { item in
                        VStack(alignment: .leading, spacing: Spacing.m) {
                            HStack(spacing: Spacing.m) {
                                CardArtView(name: item.card.name, network: item.card.network,
                                            style: item.card.art, showsShadow: false)
                                    .frame(width: 56)
                                    .accessibilityHidden(true)
                                Text(item.card.fullName)
                                    .font(.headline)
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            CardSettingsView(card: item.card, owned: item.owned)
                        }
                        .surfaceCard()
                    }
                }
            }

            Button("Continue") {
                stage = .allSet
            }
            .buttonStyle(.primary)
            .padding(.bottom, Spacing.s)
        }
        .padding(.horizontal, Spacing.screen)
        .padding(.top, Spacing.s)
    }
}

// MARK: - Page dots

private struct PageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: Spacing.s) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == current ? Theme.accent : Theme.border)
                    .frame(width: index == current ? 22 : 8, height: 8)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(current + 1) of \(count)")
    }
}
