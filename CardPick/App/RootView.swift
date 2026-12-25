//
//  RootView.swift
//  CardPick
//
//  Shows onboarding on first launch and the main tabs afterwards.
//

import SwiftUI

struct RootView: View {
    @AppStorage(AppStorageKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @Environment(CatalogStore.self) private var catalog
    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if let message = catalog.loadErrorMessage {
                EmptyStateView(systemImage: "exclamationmark.triangle",
                               title: "Card data couldn't load",
                               message: message)
                    .frame(maxHeight: .infinity)
                    .screenBackground()
            } else if hasCompletedOnboarding {
                MainTabView()
                    // Comes forward slightly as onboarding fades away.
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.96).combined(with: .opacity))
            } else {
                OnboardingView {
                    router.selectedTab = .pick
                    hasCompletedOnboarding = true
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: hasCompletedOnboarding)
        .background(Theme.background.ignoresSafeArea())
    }
}
