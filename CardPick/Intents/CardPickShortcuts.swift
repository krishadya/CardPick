//
//  CardPickShortcuts.swift
//  CardPick
//
//  The phrases people can say to Siri. They work as soon as the app is
//  installed, and Apple requires each phrase to include the app's name.
//

import AppIntents

struct CardPickShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: BestCardForStoreIntent(),
            phrases: [
                "Which card for \(\.$store) in \(.applicationName)",
                "Ask \(.applicationName) which card for \(\.$store)",
                "Best card at \(\.$store) with \(.applicationName)",
                "Which card should I use in \(.applicationName)",
            ],
            shortTitle: "Best Card for a Store",
            systemImageName: "storefront"
        )
        AppShortcut(
            intent: BestCardForCategoryIntent(),
            phrases: [
                "Which card for \(\.$category) in \(.applicationName)",
                "Ask \(.applicationName) which card for \(\.$category)",
                "Best card for \(\.$category) with \(.applicationName)",
            ],
            shortTitle: "Best Card for a Category",
            systemImageName: "square.grid.2x2"
        )
    }

    static let shortcutTileColor: ShortcutTileColor = .lime
}
