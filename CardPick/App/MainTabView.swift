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
                .tabItem { Label("Pick", systemImage: "sparkles") }
                .tag(AppTab.pick)

            WalletView()
                .tabItem { Label("Wallet", systemImage: "wallet.pass") }
                .tag(AppTab.wallet)

            ExploreView()
                .tabItem { Label("Explore", systemImage: "square.grid.2x2") }
                .tag(AppTab.explore)

            HistoryView()
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
                .tag(AppTab.history)
        }
    }
}
