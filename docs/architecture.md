# Architecture

CardPick is a small, modular SwiftUI app with no third-party dependencies.

```
CardPick/
├── App/             Entry point, tab view, onboarding gate, launch arguments for UI tests
├── Models/          Catalog types (Codable) and SwiftData models
├── Data/            Bundled JSON (cards.json, merchants.json), catalog loader, merchant search
├── Engine/          RecommendationEngine (pure Swift, no UI) and its result types
├── Features/        Onboarding, Pick, Nearby, Wallet, Explore, History, Settings, shared views
├── Intents/         Siri and Shortcuts actions
├── Shared/          Code used by both the app and the widgets
└── DesignSystem/    Colors, layout constants, card art renderer, buttons, shared components
CardPickWidgets/     Home Screen and Lock Screen widgets
CardPickTests/       Swift Testing unit tests: engine, catalog, merchant search, quick answers, nearby matching, history
CardPickUITests/     XCTest UI tests: onboarding, tabs, wallet, Pick, results, settings
scripts/             make_app_icon.swift, which draws the app icon with CoreGraphics
```

## Where data lives

| Data | Storage | Why |
|---|---|---|
| Card catalog, rewards rules, rotating schedules, card art | `cards.json`, bundled, decoded with `Codable` | Read-only reference data; works offline; easy to review |
| 1,423 merchants with aliases and categories | `merchants.json`, bundled | Same |
| Owned cards and their settings (`OwnedCard`) | SwiftData | User data that must persist |
| Copy of the wallet for widgets (`WalletSnapshot`) | App Group `UserDefaults` | Widgets run separately and can't open the app's database |
| Search history, last 25 (`SearchHistoryEntry`) | SwiftData | Stores the search, not the result, so a repeat recalculates |
| Onboarding completed, wallet layout | `@AppStorage` | Simple preferences |

The catalog is data-driven: adding a card means adding an entry to `cards.json`, without changing the engine or the card renderer.

## Recommendation engine

`RecommendationEngine` (`CardPick/Engine`) is a plain Swift struct. Its input is a `PurchaseContext` (merchant or category, in store or online, optional amount, date), the user's cards with their settings, and the catalog. For each card it:

1. Skips the card if the merchant doesn't accept its network for this channel. For example, Costco warehouses accept only Visa credit cards, while Costco.com also accepts Mastercard.
2. Collects every way the card could earn:
   - the base rate;
   - each bonus rule that matches, by category or specific merchant, taking into account the channel, exclusions, membership, the user's chosen category and end dates;
   - the current rotating category, but only if the user activated it.
3. Keeps the most valuable option. With an amount, spending caps are applied: $2,000 at 5% with a $1,500 cap counts as $1,500 at 5% plus $500 at 1%.
4. Converts points to a percent using a conservative cash value.
5. Adds warnings (caps, conditions, limited-time rates, uncertain merchant categories) and tips (activate this quarter, a membership would earn more).

Cards are ranked by value, then by fewer warnings, then by name. The result also reports ties and how much the winner beats the next-best card.

Because the engine has no UI or database code and the date is passed in, it is covered by fast unit tests with fixed dates and small test catalogs.

## Widgets, Siri and Shortcuts

Both use the same engine as the app, through `QuickPick` (`CardPick/Shared`), so every answer matches.

- **Widgets** read a small copy of the wallet that the app saves in a shared App Group each time the wallet changes. Tapping one opens a `cardpick://` link, which `AppRouter` turns into the right screen.
- **Siri and Shortcuts** offer two actions: the best card at a store and the best card for a category.

## Nearby stores

`NearbyModel` asks for the location once, only when the user opens Nearby, and asks Apple Maps for places within half a mile. It makes two requests (shops, and food and fun) because Maps returns a limited number of places at a time. `NearbyMatcher` then connects each place to a merchant by name, or to a category by the kind of place. Names must match closely and the kind of place must agree, so "Shell Beach Cafe" isn't treated as a Shell gas station. The location is never saved. Everything else in the app works offline.

## Look and motion

- **The answer comes first.** Results open with the best card, its rate and the reason. The purchase details (in store or online, amount) and the other cards follow.
- **Cards bring the color.** `CardGlow` puts a soft light behind a card, using a color from that card's own art in `cards.json`. Lime green is kept for the answer and the main action.
- **Grouped rows.** `RowGroup` puts related rows on one surface with dividers, instead of a separate box for each row.
- **Onboarding demo.** `OnboardingDemo` asks the real `RecommendationEngine` for the best card at three stores, so the demo can't show a made-up answer. `WalletIllustration` draws the wallet used on the intro, privacy and "all set" screens.
- **Motion.** Shared timings live in `Motion`. With Reduce Motion on, cards, pages and tabs stop sliding, flipping and tilting. Looping demos stop after two rounds.

## Adaptive layout

- **iPhone:** portrait only, from the iPhone SE (4.7") to the Pro Max sizes.
- **iPad:** all orientations.
- **Wide screens:** scrolling screens use `readableContentWidth()` (side margins via `contentMargins`), so content stays at most 640 points wide. Wallet's card layout becomes a two-column grid, and navigation titles switch to inline.
- **Accessibility text sizes:** the category grid switches to two columns, results rows stack vertically, and onboarding pages scroll when they don't fit.

## Technical decisions

| Decision | Choice |
|---|---|
| Minimum iOS | 17.0, the lowest version with SwiftData and `@Observable` |
| Devices | iPhone (portrait) and iPad (all orientations); dark appearance |
| Xcode | Xcode 16 project format with folder-synced groups; built and tested with Xcode 27.3 |
| Swift | Swift 5 language mode; newer default concurrency settings turned off |
| Testing | Swift Testing (unit), XCTest (UI). UI tests launch with `-uiTesting` (in-memory store, fresh onboarding); `-skipOnboarding` skips onboarding |
| Dependencies | None (Apple frameworks only) |
