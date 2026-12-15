# CardPick

**Right card. Every time.**

| | |
|---|---|
| **Developer** | Krish Adya (solo project) |
| **Course** | CSC 660/680, San Francisco State University |
| **Platform** | iOS (Swift, SwiftUI, SwiftData) |
| **Status** | All committed must-have features implemented and tested in the simulator (Phase B). Waiting for the developer's final review before submission. |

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
- Card art: no official issuer artwork is used, because its use was not clearly permitted. Every card is a stylized design drawn in code with the product name, colors close to the real card, the network name as text, and no issuer logos.

## Technical decisions

| Decision | Plan | Status |
|---|---|---|
| Minimum iOS version | iOS 17.0, the lowest version with SwiftData and `@Observable` | Applied. All unit and UI tests pass on iOS 17.2 and iOS 27.3 simulators. |
| Xcode compatibility | Project file converted to the Xcode 16 format (strict project validation turned off) so it opens in Xcode 16 and newer | Applied. Converted and built with Xcode 27.3; not yet opened in Xcode 16 itself. |
| Swift language mode | Swift 5, with Xcode's newer default concurrency settings turned off | Applied |
| Device and appearance | iPhone only, portrait, dark appearance | Applied |
| Testing | Swift Testing for unit tests, XCTest for UI tests | Applied |
| Dependencies | None (Apple frameworks only) | Current |

## Final feature list

Everything below is implemented and was tested on iOS 17.2 and iOS 27.3 simulators.

| # | Feature | What is built |
|---|---|---|
| F1 | Onboarding | Welcome, how it works and privacy pages; choose your cards; a **quick setup** step that appears only for cards with special rules (Prime membership, Discover's quarterly activation, Bank of America's choice category); confirmation. Completion is stored with `@AppStorage`. |
| F2 | Explore | All 10 cards with search, filters (no annual fee, cash back, points) and one-tap add to wallet. |
| F3 | Wallet and card details | Owned cards saved with SwiftData, shown as **full-size cards or a compact list** (the choice is remembered). Card details show your card settings, every reward rule with caps and conditions, the rotating-category calendar, fees, intro offers (kept separate), benefits, restrictions and official sources with the verification date. |
| F4 | Pick | CardPick brand header, fast merchant autocomplete over **178 Bay Area merchants** with aliases ("TJ", "Mickey D's") and typo tolerance ("chipolte"), 7 category tiles plus **More** (17 categories in total), recent searches, and a category list for unknown merchants. |
| F5 | Results | Best card with the reason it wins, a **Base rate / Bonus rate / Conditional bonus** label, **how much more it earns than the next-best card**, clearly shown ties, cap-aware estimates for an optional amount, warnings (caps, shared caps, limited-time offers, classification that may vary, rule conditions), tips (activate this quarter, Prime would earn more), cards that can't be used because of the merchant's card network, In store / Online, and category correction. Online-only merchants and categories such as streaming start on Online. |
| F6 | History | The last 25 searches grouped by day; searching the same thing again moves it to the top instead of adding a duplicate. Repeating a search recalculates with the current wallet and settings. Swipe to delete or clear all. |
| F7 | Settings | How estimates and point values work, last-checked date, official sources for every card, merchant category notice, disclaimer, privacy, and replaying onboarding. |
| F8 | Design and accessibility | Dark design with graphite and forest green surfaces and a lime accent, custom app icon, stylized card art for all 10 cards, haptics, animations, empty states, Dynamic Type (layouts switch to stacked rows and a 2-column grid at accessibility sizes), and VoiceOver labels on the main controls. |

## Setup and run

1. Install Xcode 16 or newer (built and tested with Xcode 27.3).
2. Clone the repository and open `CardPick.xcodeproj`.
3. Choose the `CardPick` scheme and an iPhone simulator running iOS 17 or later, then press Run.

No accounts, keys or network connection are needed. There are no third-party dependencies.

Run all tests from the command line (adjust the simulator name to one you have installed):

```bash
xcodebuild -project CardPick.xcodeproj -scheme CardPick -destination 'platform=iOS Simulator,name=iPhone 15' test
```

The app icon is drawn by a small script that uses only Apple frameworks. To regenerate it:

```bash
swift scripts/make_app_icon.swift
```

## How the recommendation engine works

`RecommendationEngine` (in `CardPick/Engine`) is plain Swift with no UI code. For each card in the wallet it:

1. Skips the card if the merchant doesn't accept its network for this channel (Costco warehouses accept only Visa credit cards; Costco.com also accepts Mastercard).
2. Collects every way the card could earn on the purchase: the base rate, each matching bonus rule (category or specific merchant, in store or online, exclusions, membership, the user's chosen category, end dates of limited-time offers) and the current quarter's rotating category if the user activated it.
3. Picks the most valuable option. With an amount, spending caps are applied ($2,000 at a 5% card capped at $1,500 counts $1,500 at 5% plus $500 at 1%).
4. Converts points to a percent using a conservative cash value.
5. Adds warnings and tips.

Cards are then sorted by value, then fewer warnings, then name. Everything card-specific lives in `cards.json`, so adding a card doesn't require changing the engine.

## Data sources and accuracy

**Cards.** All 10 cards were checked against official issuer websites on **December 15, 2026**. Each card lists its source pages in the app (card details and Settings → Sources). Main pages used:

| Card | Official source |
|---|---|
| Chase Freedom Unlimited | creditcards.chase.com/cash-back-credit-cards/freedom/unlimited |
| American Express Blue Cash Everyday | americanexpress.com/us/credit-cards/card/blue-cash-everyday |
| Capital One Quicksilver | capitalone.com/credit-cards/quicksilver |
| Bank of America Customized Cash Rewards | bankofamerica.com/credit-cards/products/cash-back-credit-card (plus its category and terms pages) |
| Discover it Cash Back | discover.com/credit-cards/cash-back/it-card.html and the Cashback Bonus calendar |
| Wells Fargo Active Cash | creditcards.wellsfargo.com/active-cash-credit-card |
| Capital One Savor | capitalone.com/credit-cards/savor |
| Amazon Prime Visa | creditcards.chase.com/cash-back-credit-cards/amazon-prime-rewards |
| Costco Anywhere Visa by Citi | citi.com/credit-cards/costco-anywhere-visa-card |
| Chase Sapphire Preferred | creditcards.chase.com/rewards-credit-cards/sapphire/preferred and its rewards program agreement |

Chase's rewards category FAQ and Costco's payment methods page were also used.

**Decisions and assumptions**
- **Ongoing rewards only.** Welcome bonuses, intro APRs, Bank of America's first-year extra 3%, Discover's Cashback Match and Prime Card Bonus items are shown on the card page as intro or limited-time offers and never used in recommendations. One limited-time earn rate is modeled with its end date: Sapphire Preferred's 5x on Lyft through September 30, 2027.
- **Points value.** Sapphire Preferred points are valued at 1¢, the cash value stated in Chase's rewards program agreement. Travel transfers can be worth more, but CardPick stays conservative. Cards that report cash back as points (Freedom Unlimited, Prime Visa) are treated as cash back.
- **Travel portals** (Chase Travel, Capital One Travel and Entertainment) are listed as benefits but not used for store purchases.
- **Bank of America Preferred Rewards bonuses** are not modeled because they depend on the user's bank balances.
- **Discover's rotating categories** are entered for October–December 2026 and January–March 2027, the quarters Discover had announced. Later quarters show "coming soon" until the catalog is updated.

**Merchants.** 178 Bay Area-focused merchants. A merchant's category reflects its main business, **not a confirmed merchant category code**: issuers decide categories from codes CardPick can't see. Merchants that are commonly classified differently (delivery apps, bakeries, EV charging, Clipper reloads, ticket resellers, off-price stores, AI and software subscriptions) are marked "may vary" with an explanation, and users can always change the category.

## Test results

Run on December 15, 2026 with Xcode 27.3:

| | iOS 27.3 (iPhone 18 Pro) | iOS 17.2 (iPhone 15) |
|---|---|---|
| Unit tests (Swift Testing) | 64 passed | 64 passed |
| UI tests (XCTest) | 14 passed | 14 passed |

The unit tests cover the engine (rotating dates and activation, choice categories, membership fallbacks, limited-time rules, caps changing the winner, ties, the gap to the next-best card, network restrictions, empty and one-card wallets), the real catalog (all 10 cards verified with sources, 178 merchants, Costco network rules, Prime, streaming lists, Discover Q4), merchant search (aliases, abbreviations, typos), and search history (no duplicate entries, keeping the latest 25). The UI tests cover onboarding and quick setup, all tabs, Explore, the Wallet layout toggle, category tiles, More categories, merchant search with a misspelling, the Prime setting changing a recommendation, and Settings sources.

**Checked by hand in the simulator:** wallet, card settings, layout choice and history surviving an app relaunch; repeating a search after changing settings; amount estimate with a cap; the app icon on the home screen; Dynamic Type at the largest accessibility size on Pick and Results.

**Not tested:** VoiceOver with the actual screen reader (labels and identifiers are checked only through the UI tests); a physical iPhone; opening the project in Xcode 16 itself.

## Screenshots

| Pick | Results | Card details | Wallet |
|---|---|---|---|
| ![Pick](docs/screenshots/pick.png) | ![Results](docs/screenshots/results.png) | ![Card details](docs/screenshots/card-details.png) | ![Wallet](docs/screenshots/wallet.png) |

## Demo walkthrough

1. **Onboarding.** Go through the three intro pages, select Prime Visa, Discover it and Active Cash, and show the quick setup step (Prime membership and the Discover quarter).
2. **Pick by merchant.** Type "TJ" and choose Trader Joe's, or "Mickey Ds" for McDonald's. Explain the best card, the label, and how much more it earns.
3. **Amount and caps.** Open Dining with Discover's quarter activated and enter $2,000: $1,500 earns 5% and the rest 1%, so the estimate is $80.
4. **Network rules.** Open Costco in store: American Express, Discover and Mastercard cards appear under "Can't use here". Switch to Online and Mastercard becomes available.
5. **Category correction.** Search a merchant marked "may vary" (for example DoorDash) and change the category.
6. **Unknown merchant.** Type a store that isn't listed and pick a category.
7. **Settings and sources.** Open the gear and show the sources with the verification date.
8. **History.** Repeat a search after changing a card setting and show that it recalculates.

## Known limitations

- Reward data is a snapshot from December 15, 2026. Issuers change terms, and there are no remote updates (a deferred nice-to-have).
- Spending caps assume none of the cap has been used yet; CardPick doesn't track spending.
- Merchant categories are educated guesses based on each merchant's main business, not issuer data.
- The detailed American Express terms page couldn't be loaded, so the exact definitions of "U.S. supermarkets" and "U.S. online retail" were not verified. CardPick counts online purchases of goods as online retail and shows a condition note.
- Discover's April 2027 and later categories weren't announced yet.
- Card art is a stylized approximation, not the official design.
- Nice-to-have features (MapKit, annual calculator, remote updates, widget) are not built.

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
- [x] Every committed must-have feature implemented (Phase B; tested on iOS 17.2 and 27.3 simulators)
- [ ] App complete and verified for final submission *(waiting for Krish's own review)*

## AI assistance and attributions

**AI assistance.** This project is developed with the help of Claude Code (Anthropic), an AI coding assistant. It was used for project setup, product planning, this proposal, the wireframes (generated SVGs), the development guidelines in `CLAUDE.md`, and writing the app code and tests in both phases: the Xcode project conversion, design system, card art and app icon, catalog models and loading, onboarding, wallet, Explore, Pick, the recommendation engine, results, history and settings. In Phase B it also researched the card terms on the official issuer websites, compiled the card and merchant data, ran the builds and tests, and checked the screens in the simulator. The developer directs the work, makes the product decisions, and reviews and tests AI-assisted work before relying on it.

**Attributions**
- No third-party code or packages are used so far. Any adapted tutorial code will be credited in a comment next to it.
- Card product names are trademarks of their respective issuers. CardPick is not affiliated with or endorsed by any card issuer or merchant.
- Reward data comes from the official issuer pages listed above, in the app (Settings → Sources) and in `cards.json`.
- The app icon and all card art are original drawings made for CardPick; no issuer artwork or logos are used.
