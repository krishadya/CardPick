//
//  MainTabView.swift
//  CardPick
//
//  The four main tabs. Pick is the default.
//

import SwiftUI

struct MainTabView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router

        TabView(selection: $router.selectedTab) {
            PickView()
                .tabSlide(.pick)
                .tabItem { Label("Pick", systemImage: "sparkles") }
                .tag(AppTab.pick)

            WalletView()
                .tabSlide(.wallet)
                .tabItem { Label("Wallet", systemImage: "wallet.pass") }
                .tag(AppTab.wallet)

            ExploreView()
                .tabSlide(.explore)
                .tabItem { Label("Explore", systemImage: "square.grid.2x2") }
                .tag(AppTab.explore)

            HistoryView()
                .tabSlide(.history)
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
                .tag(AppTab.history)
        }
    }
}

/// Slides a tab's screen in quickly from the side it sits on in the tab bar.
/// With Reduce Motion on, it only fades.
private struct TabSlideModifier: ViewModifier {
    let tab: AppTab
    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasSlidIn = false

    /// The first screen after launch is shown right away.
    private var isShown: Bool { hasSlidIn || router.previousTab == nil }

    private var startOffset: CGFloat {
        guard !reduceMotion, let previous = router.previousTab, previous != tab else { return 0 }
        return tab.position > previous.position ? 44 : -44
    }

    func body(content: Content) -> some View {
        content
            .offset(x: isShown ? 0 : startOffset)
            // Starting partly visible avoids a blank flash between tabs.
            .opacity(isShown ? 1 : 0.4)
            .screenBackground()
            .onAppear {
                withAnimation(.snappy(duration: 0.24)) { hasSlidIn = true }
            }
            .onDisappear { hasSlidIn = false }
    }
}

private extension View {
    func tabSlide(_ tab: AppTab) -> some View { modifier(TabSlideModifier(tab: tab)) }
}
