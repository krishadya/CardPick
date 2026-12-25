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
    /// Selected card ids in the order they were tapped, for the tray.
    @State private var selectionOrder: [String] = []
    @State private var demo: OnboardingDemo?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let pageCount = 3
    /// Cards in the welcome wallet, front to back, chosen for their different colors.
    private let welcomeCardIDs = ["wells-fargo-active-cash", "chase-freedom-unlimited",
                                  "capital-one-savor", "amex-blue-cash-everyday"]

    var body: some View {
        ZStack {
            switch stage {
            case .intro:
                intro
                    .transition(stageTransition(from: .leading))
            case .selectCards:
                selectCards
                    .transition(stageTransition(from: .trailing))
            case .quickSetup:
                quickSetup
                    .transition(stageTransition(from: .trailing))
            case .allSet:
                AllSetView(cards: selectedCards, onContinue: onFinish)
                    .transition(stageTransition(from: .trailing))
            }
        }
        // Keeps onboarding at a comfortable width on iPad.
        .frame(maxWidth: Layout.onboardingWidth)
        .frame(maxWidth: .infinity)
        .screenBackground()
        .animation(Motion.gentle, value: stage)
        .onAppear {
            // If onboarding is shown again later, start from the current wallet.
            selection = Set(ownedCards.map(\.cardID))
            selectionOrder = ownedCards.map(\.cardID)
        }
        .onChange(of: selection) { _, newSelection in
            selectionOrder.removeAll { !newSelection.contains($0) }
            selectionOrder += newSelection.subtracting(selectionOrder)
        }
    }

    private func stageTransition(from edge: Edge) -> AnyTransition {
        reduceMotion ? .opacity : .move(edge: edge).combined(with: .opacity)
    }

    // MARK: - Intro pages

    private var intro: some View {
        VStack(spacing: Spacing.xl) {
            GeometryReader { proxy in
                TabView(selection: $page) {
                    WelcomePage(cards: welcomeCardIDs.compactMap { catalog.card(id: $0) }, isActive: page == 0)
                        .scrollsWhenNeeded()
                        .tag(0)
                    HowItWorksPage(demo: demo ?? OnboardingDemo(catalog: catalog), isActive: page == 1,
                                   cardWidth: proxy.size.height < 560 ? 160 : 216)
                        .scrollsWhenNeeded()
                        .tag(1)
                    PrivacyPage(isActive: page == 2)
                        .scrollsWhenNeeded()
                        .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }

            PageDots(count: pageCount, current: page)

            Button(page == 0 ? "Get started" : page < pageCount - 1 ? "Next" : "Choose my cards") {
                if page < pageCount - 1 {
                    withAnimation { page += 1 }
                } else {
                    stage = .selectCards
                }
            }
            .buttonStyle(.primary)
            .animation(.easeOut(duration: 0.2), value: page)
            .screenMargins()
            .padding(.bottom, Spacing.l)
        }
        .sensoryFeedback(.selection, trigger: page)
        .onAppear {
            // Worked out once; the answers don't change while onboarding is open.
            if demo == nil { demo = OnboardingDemo(catalog: catalog) }
        }
    }

    // MARK: - Card selection

    private var selectCards: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            OnboardingStepHeader(title: "Which cards do you have?",
                                 message: "Select every card you own. Only the card type is saved, never card numbers.") {
                stage = .intro
            }

            CardSelectionList(cards: catalog.cards, selection: $selection)

            VStack(spacing: Spacing.m) {
                if !selectionOrder.isEmpty {
                    SelectedCardsTray(cards: selectionOrder.compactMap { catalog.card(id: $0) })
                        .transition(.opacity)
                }

                VStack(spacing: Spacing.xs) {
                    Button(selection.isEmpty ? "Select your cards" : "Continue · \(selection.count) selected") {
                        saveSelection()
                    }
                    .buttonStyle(.primary)
                    .disabled(selection.isEmpty)

                    Button {
                        saveSelection()
                    } label: {
                        Text("Skip for now")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                }
            }
            .animation(Motion.gentle, value: selectionOrder.isEmpty)
        }
        .screenMargins()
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
            OnboardingStepHeader(title: "Quick setup",
                                 message: "These cards earn differently depending on your choices. You can change this later in Wallet.") {
                stage = .selectCards
            }

            ScrollView {
                VStack(spacing: Spacing.l) {
                    ForEach(Array(cardsNeedingSetup.enumerated()), id: \.element.card.id) { index, item in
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
                        .entrance(index + 1)
                    }
                }
                .padding(.bottom, Spacing.l)
            }
            .fadingBottomEdge()

            Button("Continue") {
                stage = .allSet
            }
            .buttonStyle(.primary)
            .padding(.bottom, Spacing.s)
        }
        .screenMargins()
    }
}

// MARK: - Step header

/// The back button, title and short explanation above a setup step.
private struct OnboardingStepHeader: View {
    let title: String
    let message: String
    let onBack: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onBack) {
                Label("Back", systemImage: "chevron.left")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }

            VStack(alignment: .leading, spacing: Spacing.s) {
                Text(title)
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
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
        .animation(Motion.quick, value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(current + 1) of \(count)")
    }
}
