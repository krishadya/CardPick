//
//  OnboardingView.swift
//  CardPick
//
//  First-launch flow: three intro pages, choose your cards, then a confirmation.
//

import SwiftData
import SwiftUI

struct OnboardingView: View {
    /// Called when the user finishes onboarding.
    let onFinish: () -> Void

    private enum Stage {
        case intro
        case selectCards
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
            case .allSet:
                AllSetView(cards: selectedCards, onContinue: onFinish)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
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
                WelcomePage(cards: Array(catalog.cards.prefix(3))).tag(0)
                HowItWorksPage().tag(1)
                PrivacyPage().tag(2)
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
        stage = .allSet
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
