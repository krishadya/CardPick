<p align="center">
  <img src="docs/screenshots/app-icon.png" width="120" alt="CardPick app icon">
</p>

<h1 align="center">CardPick</h1>

<p align="center"><strong>Right card. Every time.</strong><br>
An offline iOS app that tells you which credit card you already own earns the most for a purchase.</p>

<p align="center">Swift · SwiftUI · SwiftData · iOS 17+ · iPhone and iPad · No dependencies</p>

---

CardPick answers a simple question at the checkout counter: *which of my cards should I use here?* Search a store or tap a category, and CardPick ranks the cards in your wallet, explains in plain language why the winner wins, and warns you about spending caps, activation, card-network restrictions and membership requirements. It works without an internet connection and never asks for card numbers or bank logins.

Built by **Krish Adya** as a solo final project for CSC 660/680 at San Francisco State University (version 1.0.0, December 2026).

## Why CardPick

Many people carry three or four credit cards, each with different reward rules: 3% at supermarkets, 5% in rotating categories that need activation, 2% on everything, a bonus only online, or a rate that depends on a membership. Almost nobody remembers which card earns the most, so most purchases go on whatever card is on top of the wallet.

Existing tools usually require linking bank accounts. CardPick only needs to know which card *products* you have, and all its data is bundled with the app.

It's built **Bay Area first**: the 178 merchants are stores people in San Francisco and the Bay Area actually use, from Trader Joe's and Philz Coffee to Clipper, BART and Costco.

## Screenshots

| Pick | Results | Card details | Wallet |
|---|---|---|---|
| ![Pick screen with merchant search and category tiles](docs/screenshots/pick.png) | ![Results for Costco in store](docs/screenshots/results.png) | ![Freedom Unlimited card details](docs/screenshots/card-details.png) | ![Wallet with card art](docs/screenshots/wallet.png) |

**iPad**

<img src="docs/screenshots/ipad-wallet.png" width="520" alt="Wallet on iPad with all 10 cards in a two-column grid">

## Features

- **Instant recommendations.** Search 178 merchants with nicknames and typo tolerance ("TJ", "Mickey D's", "chipolte"), or tap one of 17 categories.
- **Clear explanations.** See the best card, why it wins (base rate, bonus or conditional bonus), how much more it earns than the next card, and clearly shown ties.
- **Real-world rules.** Spending caps (including shared caps), rotating 5% categories with activation, a choose-your-own 3% category, Prime membership, merchant exclusions, online vs in-store rates, limited-time rates with end dates, and card networks (Costco warehouses take only Visa).
- **Estimates.** Enter an optional amount to see the estimated reward, with caps applied.
- **Wallet.** Your cards as realistic card art or a compact list, with card-specific settings and full reward details, fees, intro offers, benefits and official sources.
- **Explore.** Browse, search and filter the 10-card catalog and add cards.
- **History.** Your last 25 searches; repeating one recalculates with your current wallet.
- **Onboarding.** Three intro pages, card selection and a quick setup step only for cards with special rules.
- **Polish.** Dark design with forest green and lime, haptics, animations, empty states, Dynamic Type up to the largest accessibility sizes, VoiceOver labels, and layouts for every iPhone size and iPad.

**Cards in version 1.0:** Chase Freedom Unlimited · American Express Blue Cash Everyday · Capital One Quicksilver · Bank of America Customized Cash Rewards · Discover it Cash Back · Wells Fargo Active Cash · Capital One Savor · Amazon Prime Visa · Costco Anywhere Visa by Citi · Chase Sapphire Preferred.

## Tech stack

| | |
|---|---|
| Language | Swift (Swift 5 language mode) |
| UI | SwiftUI, including `sensoryFeedback`, `contentMargins` and `ViewThatFits` |
| Persistence | SwiftData (wallet, history), `@AppStorage` (preferences) |
| Data | Bundled JSON decoded with `Codable` |
| Testing | Swift Testing (unit), XCTest (UI) |
| Dependencies | None |

## Architecture

```
CardPick/App            Entry point, tab view, onboarding gate
CardPick/Models         Catalog types (Codable) and SwiftData models
CardPick/Data           cards.json, merchants.json, catalog loader, merchant search
CardPick/Engine         RecommendationEngine (pure Swift)
CardPick/Features       Onboarding, Pick, Wallet, Explore, History, Settings
CardPick/DesignSystem   Colors, layout, card art renderer, shared components
CardPickTests           Unit tests        CardPickUITests   UI tests
```

The **recommendation engine** is a plain Swift struct with no UI or database code. It receives the purchase (merchant or category, in store or online, optional amount, date), your cards with their settings, and the catalog. For each card it removes cards the merchant doesn't accept, collects every way the card could earn, applies caps, converts points at a conservative value, and adds warnings. It then ranks the cards. Everything card-specific, including the card art, lives in `cards.json`, so adding a card needs no code changes.

More detail: [docs/architecture.md](docs/architecture.md).

## Getting started

1. Install **Xcode 16 or newer**. The project was built and tested with Xcode 27.3; Xcode 15 can't open it (folder-synced groups).
2. Clone the repository and open `CardPick.xcodeproj`:
   ```bash
   git clone https://github.com/krishadya/CardPick.git
   ```
3. Choose the `CardPick` scheme and an iPhone or iPad simulator running iOS 17 or later, then press **Run**.

No accounts, keys or network connection are needed. To run all tests from the command line (use a simulator you have installed):

```bash
xcodebuild -project CardPick.xcodeproj -scheme CardPick -destination 'platform=iOS Simulator,name=iPhone 15' test
```

The app icon is drawn by a script that uses only Apple frameworks: `swift scripts/make_app_icon.swift`.

## Supported devices

| | |
|---|---|
| Minimum iOS | 17.0 |
| iPhone | Portrait, from iPhone SE (4.7") to Pro Max sizes |
| iPad | All orientations; content stays at a readable width, and Wallet uses a two-column grid |
| Appearance | Dark |

**Tested in the simulator:** iPhone SE (3rd generation) and iPhone 15 on iOS 17.2; iPhone 18 Pro and iPad Pro 13-inch (M5) on iOS 27.3, including iPad landscape. Not tested on physical devices.

## Data sources and accuracy

- All reward data comes from **official issuer websites**, checked on **December 15, 2026**. Each card lists its source pages in the app (card details and Settings → Sources).
- Missing details are never guessed: anything that couldn't be verified is left out.
- Points are valued conservatively (Sapphire Preferred at 1¢, its stated cash value). Welcome bonuses and intro offers are shown but never used in recommendations.
- Merchant categories reflect each store's main business, not a confirmed merchant category code. Uncertain ones are labeled "may vary", and you can always change the category.
- All results are estimates; actual rewards depend on each issuer's terms.

Full source list, assumptions and limitations: [docs/data-sources.md](docs/data-sources.md). Card art references: [docs/card-artwork.md](docs/card-artwork.md).

## Privacy

- CardPick stores only which card *products* you own and your search history, on your device.
- It never asks for card numbers, CVVs, expiration dates, bank logins or other personal financial information.
- No accounts, servers or analytics. The app works fully offline.

## Testing

Run on December 15, 2026 with Xcode 27.3:

| | iOS 27.3 (iPhone 18 Pro) | iOS 17.2 (iPhone 15) |
|---|---|---|
| Unit tests (Swift Testing) | 65 passed | 65 passed |
| UI tests (XCTest) | 14 passed | 14 passed |

- **Unit tests** cover:
  - the engine: rotating dates and activation, choice categories, membership, limited-time rules, caps changing the winner, ties, the gap to the next card, network restrictions, empty and one-card wallets;
  - the real catalog: all 10 cards with sources, 178 merchants, readable card summaries, Costco network rules, Prime, Discover's quarter;
  - merchant search: aliases, abbreviations, typos;
  - history: no duplicates, last 25 kept.
- **UI tests** cover onboarding and quick setup, every tab, Explore, the wallet layout toggle, categories, misspelled merchant search, a card setting changing a recommendation, and Settings sources.
- **Checked by hand:** persistence across relaunches, layouts on iPhone SE, iPhone 18 Pro and iPad (portrait and landscape), the largest accessibility text sizes, and the app icon.
- **Not tested:** VoiceOver with the real screen reader, physical devices, and opening the project in Xcode 16 itself.

## Known limitations

- Reward data is a snapshot from December 15, 2026, with no remote updates.
- Spending caps assume none of the cap has been used yet; CardPick doesn't track spending.
- Discover's categories from April 2027 on weren't announced yet.
- Card art is a stylized recreation, not the issuers' official artwork (see [card-artwork.md](docs/card-artwork.md)).
- The nice-to-have features below are not built.

## Roadmap

Ideas for after version 1.0 (the nice-to-have features from the proposal):

- Nearby merchant discovery with MapKit
- Annual rewards calculator
- Remote catalog updates
- Home Screen widget

---

# Project proposal (CSC 660/680)

This section is the original course proposal, kept here as required.

| | |
|---|---|
| **Developer** | Krish Adya (solo project; owns every feature) |
| **Course** | CSC 660/680, San Francisco State University |
| **Platform** | iOS (Swift, SwiftUI, SwiftData) |
| **Status** | Version 1.0.0: every committed must-have feature is implemented and verified |

## Proposal

CardPick is an offline-first iOS app that tells you, in seconds, which credit card **you already own** earns the most for a purchase. You tell it which cards you have (just the product, never the number), then search a store or tap a spending category. CardPick ranks your cards, explains in plain language why the winner wins, and warns you about conditions such as spending caps, activation requirements, card-network restrictions and membership requirements.

All card and merchant data is bundled with the app, so it works without an internet connection, and it never asks for card numbers, CVVs or bank logins.

**Problem and motivation.** Many people carry three or four credit cards with different reward rules, and at the checkout almost nobody remembers which card earns the most. Existing solutions usually require linking bank accounts or sharing card numbers, which many people are not comfortable with.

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

The final app goes beyond a few of these targets: 178 merchants instead of 100, 17 categories (7 tiles plus More), and iPad support.

## Nice-to-have features (only after every must-have works)

- Nearby merchant discovery using MapKit
- Annual rewards calculator
- Remote catalog updates
- Home Screen widget

None of these were started; they're listed under Roadmap.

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

A demo script that covers every feature: [docs/demo-walkthrough.md](docs/demo-walkthrough.md).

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
- [x] Every committed must-have feature implemented
- [x] App complete and verified for final submission (version 1.0.0: clean build, 65 unit and 14 UI tests passing on iOS 17.2 and 27.3, December 15, 2026)

## AI assistance and attributions

**AI assistance.** This project was developed with the help of Claude Code (Anthropic), an AI coding assistant. It was used for:

- project setup, product planning, this proposal, the wireframes (generated SVGs) and the development guidelines in `CLAUDE.md`;
- writing the app code and tests: the Xcode project conversion, design system, card art and app icon, catalog models and loading, onboarding, wallet, Explore, Pick, the recommendation engine, results, history and settings;
- researching card terms on the official issuer websites and compiling the card and merchant data;
- the final phase: iPad and adaptive layouts, redrawing the card art against the issuers' card images, cleaning up the repository, and this README;
- running builds and tests and checking screens in the simulator.

The developer directs the work, makes the product decisions, and reviews and tests AI-assisted work before relying on it. One early commit includes an AI co-author line, which is why Claude appears among the repository's GitHub contributors.

**Attributions**
- No third-party code or packages are used.
- Card product names are trademarks of their respective issuers. CardPick is not affiliated with or endorsed by any card issuer or merchant.
- Reward data comes from the official issuer pages listed in [docs/data-sources.md](docs/data-sources.md), in the app (Settings → Sources) and in `cards.json`.
- The app icon and all card art are original drawings made in code for CardPick; no issuer artwork or logos are bundled.
