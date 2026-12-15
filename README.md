# CardPick

**Right card. Every time.**

| | |
|---|---|
| **Developer** | Krish Adya (solo project) |
| **Course** | CSC 660/680, San Francisco State University |
| **Platform** | iOS (Swift, SwiftUI, SwiftData) |
| **Status** | Working prototype (Phase A) complete. Full catalog, verified data and remaining features in progress. |

---

## Problem and motivation

Many people carry three or four credit cards, each with different reward rules: 3% at supermarkets, 5% in rotating categories that need activation, 2% on everything, a bonus only for online purchases, a card that only works with a membership. At the checkout counter almost nobody remembers which card earns the most, so most purchases go on whatever card is on top of the wallet, and the rewards they are already paying for (through annual fees or interest) are left behind.

Existing solutions usually require linking bank accounts or sharing card numbers, which many people are not comfortable with.

## Proposal

CardPick is an offline-first iOS app that tells you, in seconds, which credit card **you already own** earns the most for a purchase. You tell it which cards you have (just the product, never the number), then search a store or tap a spending category. CardPick ranks your cards, explains in plain language why the winner wins, and warns you about conditions such as spending caps, activation requirements, card-network restrictions and membership requirements.

All card and merchant data is bundled with the app, so it works without an internet connection, and it never asks for card numbers, CVVs or bank logins.

## Must-have features (committed)

| # | Feature | What it includes |
|---|---|---|
| F1 | **Onboarding and initial card selection** | Three short intro screens (welcome, how it works, privacy), multi-select of owned cards, quick setup for cards with special rules. Shown once (AppStorage flag). |
| F2 | **Card catalog and Explore tab** | 10 popular US cards in a bundled JSON catalog with rewards, annual fee, benefits, restrictions, official source URLs and verification dates. Searchable and filterable; add cards to the wallet. |
| F3 | **Wallet and card details** | Owned cards saved with SwiftData and shown as recognizable card art. Card detail screen and card-specific settings (rotating-category activation, selectable 3% category, membership). Remove cards. |
| F4 | **Pick: merchant and category search** | Search across 100 popular US merchants (California-focused) with autocomplete, 8 quick category tiles, online vs in-store context, manual category correction, and a category fallback for unknown merchants. |
| F5 | **Recommendation engine and results** | Ranks owned cards by effective reward rate, explains the winner, optional purchase amount with estimated rewards, comparison of other cards, and warnings for caps, activation, membership, merchant exclusions and network restrictions. Unit-tested with Swift Testing. |
| F6 | **History and repeat search** | The last 25 searches, saved with SwiftData. One tap re-runs a search with the current wallet and settings. |
| F7 | **Settings, sources and disclaimers** | Explains how estimates and point values work, lists data sources with verification dates, shows the disclaimer, and lets you reset onboarding. |
| F8 | **Polished, accessible interface** | Consistent dark design system, card art, empty states, helpful errors, subtle animations, haptics, Dynamic Type and VoiceOver labels. |

### Supported cards (version 1.0)

1. Chase Freedom Unlimited
2. American Express Blue Cash Everyday
3. Capital One Quicksilver
4. Bank of America Customized Cash Rewards
5. Discover it Cash Back
6. Wells Fargo Active Cash
7. Capital One Savor
8. Amazon Prime Visa
9. Costco Anywhere Visa by Citi
10. Chase Sapphire Preferred

This is a curated selection of mainstream cards relevant to California consumers, not a statistical ranking of card ownership. The catalog is data-driven, so more cards can be added later without changing the recommendation engine.

## Nice-to-have features (only after every must-have works)

- Nearby merchant discovery using MapKit
- Annual rewards calculator
- Remote catalog updates
- Home Screen widget

## Wireframes

Wireframes for every must-have feature are in [`wireframes/`](wireframes/README.md):

[Onboarding](wireframes/01-onboarding.svg) ·
[Card selection](wireframes/02-card-selection.svg) ·
[Pick](wireframes/03-pick.svg) ·
[Search and category](wireframes/04-search-and-category.svg) ·
[Online vs in-store](wireframes/05-online-vs-in-store.svg) ·
[Results](wireframes/06-results.svg) ·
[Wallet](wireframes/07-wallet.svg) ·
[Explore](wireframes/08-explore.svg) ·
[Card details and settings](wireframes/09-card-detail-and-settings.svg) ·
[History](wireframes/10-history.svg) ·
[Settings and sources](wireframes/11-settings-and-sources.svg)

![Pick screen wireframe](wireframes/03-pick.svg)

## Estimated hours and ownership

This is a solo project, so every feature is owned by **Krish Adya**.

| Feature | Owner | Estimated hours |
|---|---|---|
| Project setup and data architecture (models, JSON loading) | Krish Adya | 1.25 |
| F1 Onboarding and initial card selection | Krish Adya | 1.0 |
| F2 Card catalog (research and verify 10 cards) and Explore | Krish Adya | 2.0 |
| F3 Wallet, card details and card settings | Krish Adya | 1.25 |
| F4 Pick: merchant data (100), search, categories, context | Krish Adya | 1.75 |
| F5 Recommendation engine, results screen and tests | Krish Adya | 2.5 |
| F6 History and repeat search | Krish Adya | 0.5 |
| F7 Settings, sources and disclaimers | Krish Adya | 0.5 |
| F8 Design system, card art, polish and accessibility | Krish Adya | 1.5 |
| **Total workload** | **Krish Adya** | **12.25** |

## Navigation

```
First launch:  Welcome → How it works → Privacy → Select cards → Quick setup (if needed) → Pick

Tab bar:  Pick (default) | Wallet | Explore | History
  Pick     → search / category tile / recent search → Results → category correction
           → ⚙ Settings → sources, point values, privacy, reset onboarding
  Wallet   → Card details → Card settings
  Explore  → Card details → Add to wallet
  History  → Results, recalculated with the current wallet
```

## Architecture

A simple, modular SwiftUI app. No external dependencies.

```
CardPick/
├── App/             App entry point, tab view, onboarding gate
├── Models/          Catalog types (Codable) and SwiftData models
├── Data/            Bundled JSON (cards.json, merchants.json) and the catalog loader
├── Engine/          RecommendationEngine (pure Swift, no UI) and its result types
├── Features/        Onboarding, Pick, Wallet, Explore, History, Settings
└── DesignSystem/    Colors, typography, CardArtView, buttons, shared components
CardPickTests/       Swift Testing unit tests for the engine, catalog loading and merchant search
CardPickUITests/     XCTest UI tests for onboarding, navigation, wallet and Pick flows
```

**Where data lives**

| Data | Storage | Why |
|---|---|---|
| Card catalog, merchants, rotating-category schedules | Bundled JSON, decoded with `Codable` | Read-only reference data; works offline; easy to review and extend |
| Owned cards and their settings (`OwnedCard`) | SwiftData | User data that must persist |
| Search history, last 25 (`SearchHistoryEntry`) | SwiftData | User data; stores the search, not the result, so repeats recalculate |
| Onboarding completed | `@AppStorage` | A single true/false value |

**Recommendation engine.** `RecommendationEngine` is a plain Swift struct with no SwiftUI or SwiftData code, which makes it easy to test. It takes the purchase (merchant or category, online or in store, optional amount), the user's cards with their settings, the catalog and today's date, and returns a ranked list. Each result includes the rule that applied, the effective return in percent, the estimated reward, a short explanation and any warnings. Points are converted to an effective percent using a documented, conservative, issuer-specific redemption value, so cash back and points can be compared fairly. Ties are broken by fewer warnings, then by name.

## Privacy and data accuracy

**Privacy**
- CardPick stores only which card *products* you own (for example "Chase Freedom Unlimited") and your search history, on your device.
- It never asks for card numbers, CVVs, expiration dates, bank logins or personal financial information.
- No accounts, no servers, no analytics. The core app works fully offline.

**Data accuracy**
- Reward rates come only from official issuer websites. Each card records its source URLs and the date it was verified.
- Missing rates are never guessed. If something cannot be verified, it is left out and the app says so.
- The engine accounts for rotating categories and activation, selectable categories, spending caps, merchant exclusions (for example superstores and warehouse clubs), online vs in-store rules, card-network restrictions (for example Visa-only warehouses) and membership requirements.
- Issuers decide a purchase's category from the merchant's code, which CardPick cannot see. Uncertain merchant categories are labeled, and you can always correct the category.
- Results are clearly labeled as estimates; actual rewards depend on each issuer's terms.
- Card art: official issuer artwork will be used only if its use is clearly permitted. Otherwise CardPick uses stylized designs with the product name and approximate colors, and no issuer logos.

## Technical decisions

| Decision | Plan | Status |
|---|---|---|
| Minimum iOS version | iOS 17.0, the lowest version with SwiftData and `@Observable` | Applied. Builds and unit tests pass on iOS 17.2 and iOS 27.3 simulators. |
| Xcode compatibility | Project file converted to the Xcode 16 format (strict project validation turned off) so it opens in Xcode 16 and newer | Applied. Converted and built with Xcode 27.3; not yet opened in Xcode 16 itself. |
| Swift language mode | Swift 5, with Xcode's newer default concurrency settings turned off | Applied |
| Device and appearance | iPhone only, portrait, dark appearance | Applied |
| Testing | Swift Testing for unit tests, XCTest for UI tests | Applied |
| Dependencies | None (Apple frameworks only) | Current |

## Current status

**Phase A (working prototype) is complete** and tagged `milestone-2-prototype`. Working and tested on the simulator:

- Onboarding: welcome, how it works, privacy, choosing your cards, and a confirmation screen. Completion is remembered.
- Four tabs: Pick, Wallet, Explore and History.
- Wallet saved with SwiftData (verified across app relaunches), card details, and removing cards.
- Explore: search, filters and adding cards to the wallet.
- Pick: merchant search with autocomplete, 8 category tiles, recent searches, and a category fallback for unknown merchants.
- Results: best card with the reason it wins, other cards ranked, cards that can't be used at the merchant, cap warnings, In store / Online, optional amount with estimated reward, and category correction.
- History: the last 25 searches; repeating one recalculates with the current wallet.
- Basic Settings: how estimates work, data status, privacy, and replaying onboarding.
- Tests: 33 unit tests (engine, catalog loading, merchant search) and 8 UI tests.

**Important:** the prototype uses **placeholder data** (3 cards, 17 merchants) that has **not been verified** against issuer websites. It is clearly labeled as prototype data in the app. Verified data for all 10 cards and 100 merchants comes in Phase B.

**Still to do (Phase B):** the full verified catalog, card-specific settings (rotating activation, selectable category, membership), the complete Settings with per-card sources, the remaining warnings (activation, membership, exclusions in the UI), and an accessibility and polish pass.

### Build and test

Open `CardPick.xcodeproj` in Xcode 16 or newer and run the `CardPick` scheme on an iPhone simulator with iOS 17 or later. From the command line (adjust the simulator name to one you have installed):

```bash
xcodebuild -project CardPick.xcodeproj -scheme CardPick -destination 'platform=iOS Simulator,name=iPhone 15' test
```

## University milestones

All deliverables are submitted together at the end of the semester. The three milestones below are internal checkpoints, and every item stays listed until the final submission. Krish submits the project to iLearn manually.

### Milestone 1: Getting set up
- [x] Decide individual or group: working individually
- [x] Create GitHub project
- [ ] Submit GitHub link to iLearn *(done manually by Krish)*
- [x] README with project proposal
- [x] Developer name in README
- [x] Project proposal
- [x] Must-have features defined
- [x] Nice-to-have features defined
- [x] Basic wireframes for main features
- [x] Scope appropriate for a solo developer

### Milestone 2: Prototype
- [x] Implementation hours estimated for each feature
- [x] Feature ownership assigned and total workload calculated (solo: Krish Adya, 12.25 h)
- [x] Wireframes for every must-have feature
- [x] Must-have features finalized (committed December 15, 2026)
- [x] Working UI prototype of key parts of the app (tagged `milestone-2-prototype`; uses unverified placeholder data)

### Milestone 3: Submission
- [ ] Every committed must-have feature implemented
- [ ] App complete and verified for final submission

## AI assistance and attributions

**AI assistance.** This project is developed with the help of Claude Code (Anthropic), an AI coding assistant. So far it has been used for project setup, product planning, this proposal, the wireframes (generated SVGs), the development guidelines in `CLAUDE.md`, and writing the Phase A prototype code and tests: the Xcode project conversion, design system and card art, catalog models and loading, onboarding, wallet, Explore, Pick, the recommendation engine, results, history and settings. It also ran the builds and tests and checked the screens in the simulator. The developer directs the work, makes the product decisions, and reviews and tests AI-assisted work before relying on it. This section will be kept up to date as the project progresses.

**Attributions**
- No third-party code or packages are used so far. Any adapted tutorial code will be credited in a comment next to it.
- Card product names are trademarks of their respective issuers. CardPick is not affiliated with or endorsed by any card issuer or merchant.
- Reward data sources (official issuer pages) will be listed per card in the app and in the catalog data.
