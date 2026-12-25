<p align="center">
  <img src="docs/screenshots/app-icon.png" width="120" alt="CardPick app icon">
</p>

<h1 align="center">CardPick</h1>

<p align="center"><strong>Right card. Every time.</strong><br>
A privacy-first iOS app that helps you pick the right credit card for every purchase.</p>

<p align="center">Swift · SwiftUI · SwiftData · iOS 17+ · iPhone and iPad · No dependencies</p>

---

CardPick answers a simple question at the checkout counter: *which of my cards should I use here?* Search a store or tap a category. CardPick ranks the cards you already own, explains in plain language why the winner wins, and warns you about spending caps, activation, card-network restrictions and membership requirements. Everything except the optional nearby map works offline, and it never asks for card numbers or bank logins.

## Motivation

Many people carry three or four credit cards, each with different reward rules: 3% at supermarkets, 5% in rotating categories that need activation, 2% on everything, a bonus only online, or a rate that depends on a membership. Almost nobody remembers which card earns the most, so most purchases go on whatever card is on top of the wallet. Existing tools usually require linking bank accounts.

CardPick only needs to know which card *products* you have, and all its data is bundled with the app. It's built **Bay Area first**: its 288 merchants are places people in San Francisco and the Bay Area actually use, from Trader Joe's and Philz Coffee to Clipper, BART and Costco.

## Screenshots

| Pick | Results | Card details | Wallet |
|---|---|---|---|
| ![Pick screen with merchant search and category tiles](docs/screenshots/pick.png) | ![Results for Trader Joe's with the best card, its rate and the reasons](docs/screenshots/results.png) | ![Freedom Unlimited card details](docs/screenshots/card-details.png) | ![Wallet with card art](docs/screenshots/wallet.png) |

| Welcome | How it works | Stores near me | Widgets |
|---|---|---|---|
| <img src="docs/screenshots/onboarding-welcome.png" width="240" alt="Welcome page with cards rising out of a wallet"> | <img src="docs/screenshots/onboarding-demo.png" width="240" alt="Demo page showing the best card for Trader Joe's"> | <img src="docs/screenshots/nearby.png" width="240" alt="Map and list of nearby stores with the best card for each"> | <img src="docs/screenshots/widgets.png" width="240" alt="Search bar widget and best card widget on the Home Screen"> |

**iPad**

<img src="docs/screenshots/ipad-wallet.png" width="520" alt="Wallet on iPad with 10 cards in a two-column grid">

## Features

- **Instant recommendations.** Search 288 merchants with nicknames and typo tolerance ("TJ", "Mickey D's", "chipolte"), or pick one of 17 spending categories.
- **Stores near me.** See the stores around you on a map, each with your best card. Optional, and the only feature that uses your location.
- **Widgets.** A search bar with category shortcuts, your best cards for everyday categories, and small and Lock Screen widgets for one category.
- **Siri and Shortcuts.** Ask CardPick for the best card at a store or for a category.
- **Clear explanations.** See the best card first, why it wins (base rate, bonus or conditional bonus), how much more it earns than the next card, and clearly shown ties.
- **Real-world rules.** Supports:
  - spending caps, including caps shared between categories;
  - rotating 5% categories that need activation;
  - a choose-your-own 3% category and Prime membership;
  - merchant exclusions and online vs in-store rates;
  - limited-time rates with end dates;
  - card networks (Costco warehouses accept only Visa).
- **Estimates.** Enter an optional amount to see the estimated reward, with caps applied.
- **Wallet.** Your cards are shown as realistic card art or a compact list, with card-specific settings, full reward details, fees, intro offers, benefits and official sources.
- **Explore.** Browse, search and filter the catalog, and add cards.
- **History.** Your last 25 searches; repeating one recalculates with your current wallet.
- **Onboarding.** Three intro pages, including a short demo that uses the real recommendation engine, then card selection and a quick setup step only for cards with special rules.
- **Polish.** Dark design, haptics, smooth animations (reduced with Reduce Motion), loading placeholders, empty states, Dynamic Type up to the largest accessibility sizes, VoiceOver labels, and layouts for every iPhone size and iPad.

**Supported cards (25):** Chase Freedom Unlimited · American Express Blue Cash Everyday · Capital One Quicksilver · Bank of America Customized Cash Rewards · Discover it Cash Back · Wells Fargo Active Cash · Capital One Savor · Amazon Prime Visa · Costco Anywhere Visa by Citi · Chase Sapphire Preferred · Chase Freedom Flex · Chase Sapphire Reserve · Citi Double Cash · Citi Strata Premier · American Express Gold Card · American Express Blue Cash Preferred · American Express Platinum Card · Capital One Venture Rewards · Capital One Venture X · Wells Fargo Autograph · Bank of America Unlimited Cash Rewards · Bank of America Travel Rewards · Apple Card · Target Circle Card Mastercard · PayPal Cashback.

## Tech stack

| | |
|---|---|
| Language | Swift |
| UI | SwiftUI |
| System features | WidgetKit, App Intents, MapKit, Core Location |
| Persistence | SwiftData (wallet, history), `@AppStorage` (preferences), App Group (widgets) |
| Data | Bundled JSON decoded with `Codable` |
| Testing | Swift Testing (unit), XCTest (UI) |
| Dependencies | None |

## Architecture

```
CardPick/App            Entry point, tab view, onboarding gate
CardPick/Models         Catalog types (Codable) and SwiftData models
CardPick/Data           cards.json, merchants.json, catalog loader, merchant search
CardPick/Engine         RecommendationEngine (pure Swift)
CardPick/Features       Onboarding, Pick, Nearby, Wallet, Explore, History, Settings
CardPick/Intents        Siri and Shortcuts actions
CardPick/Shared         Code used by both the app and the widgets
CardPick/DesignSystem   Colors, layout, card art renderer, shared components
CardPickWidgets         Home Screen and Lock Screen widgets
CardPickTests           Unit tests        CardPickUITests   UI tests
```

The **recommendation engine** is a plain Swift struct with no UI or database code. It receives the purchase (merchant or category, in store or online, optional amount, date), your cards with their settings, and the catalog. For each card it:

1. removes the card if the merchant doesn't accept its network;
2. collects every way the card could earn;
3. applies spending caps;
4. converts points to cash at a conservative value;
5. adds warnings.

It then ranks the cards. Everything card-specific, including the card art, lives in `cards.json`, so adding a card needs no code changes.

More detail: [docs/architecture.md](docs/architecture.md).

## Getting started

1. Install **Xcode 16 or newer** (Xcode 15 can't open the project).
2. Clone the repository and open `CardPick.xcodeproj`:
   ```bash
   git clone https://github.com/krishadya/CardPick.git
   ```
3. Choose the `CardPick` scheme and an iPhone or iPad simulator running iOS 17 or later, then press **Run**.

No accounts or keys are needed, and only the nearby map uses the network. To run on a physical device, choose your own team, bundle identifiers and App Group in Signing & Capabilities. To regenerate the app icon, run `swift scripts/make_app_icon.swift`.

## Device compatibility

| | |
|---|---|
| Minimum iOS | 17.0 |
| iPhone | Portrait, from iPhone SE (4.7") to Pro Max sizes |
| iPad | All orientations; content stays at a readable width |
| Appearance | Dark |

Tested in the simulator on iPhone SE (3rd generation) with iOS 17.2, and on iPhone 18 Pro and iPad Pro 13-inch with iOS 27.3.

## Testing

Run all tests from the command line (use a simulator you have installed):

```bash
xcodebuild -project CardPick.xcodeproj -scheme CardPick -destination 'platform=iOS Simulator,name=iPhone 15' test
```

Latest results (Xcode 27.3). The unit tests are from the version 1.2 branch. The full UI suite last ran on the iPhone 18 Pro and iPad with the new card art, before the newest stores were added, and on the iPhone SE for version 1.1.0:

| | iPhone 18 Pro (iOS 27.3) | iPhone SE (iOS 17.2) | iPad Pro 13-inch (iOS 27.3) |
|---|---|---|---|
| Unit tests (Swift Testing) | 92 passed | 92 passed | 92 passed |
| UI tests (XCTest) | 15 passed | 15 passed | 15 passed |

- **Unit tests** cover:
  - the recommendation engine: rotating categories and activation, chosen categories, memberships, limited-time rates, caps, ties and network restrictions;
  - the real catalog: all 25 cards with sources, and the 288 merchants;
  - merchant search: typos, and every store found by its name and nicknames;
  - widget and Siri answers, widget links, and matching nearby stores;
  - search history;
  - the onboarding demo: every example has one clear winner.
- **UI tests** cover onboarding, every tab, the wallet, category and merchant searches, nearby, and settings.

## Privacy

- CardPick stores only which card *products* you own and your search history, on your device.
- It never asks for card numbers, CVVs, expiration dates, bank logins or other personal financial information.
- Location is optional. When you open Stores near me, your location is sent to Apple Maps to find stores, and CardPick doesn't save it.
- No accounts, servers or analytics.

## Data sources and limitations

- All reward data comes from **official issuer websites**, checked between **December 15 and December 24, 2026**. Each card lists its sources in the app.
- Anything that couldn't be verified was left out.
- Points are valued conservatively. Welcome bonuses and intro offers are shown but never used in recommendations.
- Merchant categories reflect each store's main business, not issuer data. Uncertain ones are labeled "may vary" and can be changed.
- Results are estimates; actual rewards depend on each issuer's terms.
- Reward data is a snapshot, and there are no remote updates yet.
- Spending caps assume none of the cap has been used yet.

Full source list and assumptions: [docs/data-sources.md](docs/data-sources.md). Card art references: [docs/card-artwork.md](docs/card-artwork.md).

## Roadmap

- Annual rewards calculator
- Remote catalog updates

Added in version 1.1: nearby stores, widgets, Siri and Shortcuts, and 15 more cards.

## Acknowledgments

- Developed with assistance from AI development tools.
- No third-party code or packages are used.
- The app icon and card art are original designs drawn in code. No issuer artwork or issuer logos are included. The Visa, Mastercard and Discover marks are drawn in code, belong to their owners, and only show which network a card uses.
- Card product names are trademarks of their respective issuers. CardPick is not affiliated with or endorsed by any card issuer or merchant.

---

## Project proposal

**Developer:** Krish Adya (solo project, CSC 660/680, San Francisco State University)

**Proposal.** An offline-first iOS app that tells users, in seconds, which credit card they already own earns the most for a purchase, based on a merchant or spending category, without collecting card numbers or bank logins. The motivation is described [above](#motivation).

**Must-have features**

| # | Feature |
|---|---|
| F1 | Onboarding and initial card selection |
| F2 | Card catalog (10 cards, bundled JSON with sources) and Explore tab |
| F3 | Wallet with card art, card details and card-specific settings |
| F4 | Pick: merchant search with autocomplete, category tiles, online vs in-store, category correction and fallback |
| F5 | Recommendation engine and results with explanations, estimates and warnings |
| F6 | History of the last 25 searches with repeat search |
| F7 | Settings, sources and disclaimers |
| F8 | Polished, accessible interface (Dynamic Type, VoiceOver, haptics) |

**Nice-to-have features:** MapKit nearby merchants and a Home Screen widget (both added in version 1.1), an annual rewards calculator and remote catalog updates.

**Estimated hours and ownership.** Every feature is owned by Krish Adya.

| Feature | Owner | Estimated hours |
|---|---|---|
| Project setup and data architecture | Krish Adya | 1.25 |
| F1 Onboarding | Krish Adya | 1.0 |
| F2 Catalog and Explore | Krish Adya | 2.0 |
| F3 Wallet and card details | Krish Adya | 1.25 |
| F4 Pick | Krish Adya | 1.75 |
| F5 Engine and results | Krish Adya | 2.5 |
| F6 History | Krish Adya | 0.5 |
| F7 Settings and sources | Krish Adya | 0.5 |
| F8 Design and accessibility | Krish Adya | 1.5 |
| **Total workload** | **Krish Adya** | **12.25** |

**Prototype.** The working UI prototype from Milestone 2 is tagged [`milestone-2-prototype`](https://github.com/krishadya/CardPick/tree/milestone-2-prototype).

**Wireframes** ([overview](wireframes/README.md)):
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
