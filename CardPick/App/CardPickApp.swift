//
//  CardPickApp.swift
//  CardPick
//
//  The app's entry point. It creates the shared catalog, navigation state and
//  SwiftData database, then shows RootView.
//

import AppIntents
import SwiftData
import SwiftUI

@main
struct CardPickApp: App {
    @State private var catalog = CatalogStore()
    @State private var router = AppRouter()
    private let modelContainer: ModelContainer

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let isUITesting = arguments.contains(LaunchArguments.uiTesting)
        if isUITesting {
            // UI tests start from a known state: onboarding reset unless told to skip it.
            UserDefaults.standard.set(arguments.contains(LaunchArguments.skipOnboarding),
                                      forKey: AppStorageKeys.hasCompletedOnboarding)
            UserDefaults.standard.removeObject(forKey: "walletLayout")
        }
        modelContainer = Self.makeModelContainer(inMemory: isUITesting)
        Appearance.apply()
        // Keeps Siri and the widgets in step with the wallet, also after an app update.
        WalletActions.updateSnapshot(from: modelContainer.mainContext)
        CardPickShortcuts.updateAppShortcutParameters()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(catalog)
                .environment(router)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
                .onOpenURL { url in
                    if let category = DeepLink.category(from: url) {
                        router.open(.category(category))
                    }
                }
        }
        .modelContainer(modelContainer)
    }

    private static func makeModelContainer(inMemory: Bool) -> ModelContainer {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory)
        do {
            return try ModelContainer(for: OwnedCard.self, SearchHistoryEntry.self,
                                      configurations: configuration)
        } catch {
            fatalError("Could not create the CardPick database: \(error)")
        }
    }
}
