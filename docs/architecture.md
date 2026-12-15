# Architecture

CardPick is a small, modular SwiftUI app with no third-party dependencies.

```
CardPick/
├── App/             Entry point, tab view, onboarding gate, launch arguments for UI tests
├── Models/          Catalog types (Codable) and SwiftData models
├── Data/            Bundled JSON (cards.json, merchants.json), catalog loader, merchant search
├── Engine/          RecommendationEngine (pure Swift, no UI) and its result types
├── Features/        Onboarding, Pick, Wallet, Explore, History, Settings, shared views
└── DesignSystem/    Colors, layout constants, card art renderer, buttons, shared components
CardPickTests/       Swift Testing unit tests: engine, catalog, merchant search, history
CardPickUITests/     XCTest UI tests: onboarding, tabs, wallet, Pick, results, settings
scripts/             make_app_icon.swift, which draws the app icon with CoreGraphics
```

## Where data lives

| Data | Storage | Why |
|---|---|---|
| Card catalog, rewards rules, rotating schedules, card art | `cards.json`, bundled, decoded with `Codable` | Read-only reference data; works offline; easy to review |
| 178 merchants with aliases and categories | `merchants.json`, bundled | Same |
| Owned cards and their settings (`OwnedCard`) | SwiftData | User data that must persist |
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
