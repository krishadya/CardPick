# CardPick

**Right card. Every time.** Solo iOS final project for CSC 660/680 at San Francisco State University.

- **Developer:** Krish Adya (all features are owned by Krish)
- **Repository:** https://github.com/krishadya/CardPick.git
- **Full proposal, features, estimates and milestone checklist:** `README.md`
- **Wireframes:** `wireframes/` (index in `wireframes/README.md`)

## Product summary

An offline-first iOS app that recommends which credit card the user **already owns** earns the best rewards for a purchase, based on a merchant or a spending category. It must be fast (best card within seconds), accurate, private and polished. It is a premium consumer fintech product, not a generic class project.

The app must **never** collect or store card numbers, CVVs, expiration dates, bank logins or other sensitive financial information.

## Approved scope

### Must-have features (committed; implement all of them)
- **F1** Onboarding: 3 intro screens (welcome, how it works, privacy), multi-select of owned cards, quick setup for cards with special rules. Completion is stored in `@AppStorage`.
- **F2** Catalog and Explore tab: 10 cards in bundled JSON with source URLs and verification dates; searchable and filterable; add to wallet.
- **F3** Wallet (SwiftData) with card art, card details and card-specific settings (rotating activation, selectable category, membership). Remove cards.
- **F4** Pick: search over 100 US merchants (California-focused) with autocomplete, 8 category tiles, online vs in-store context, manual category correction, and a category fallback for unknown merchants.
- **F5** Recommendation engine and results: ranked cards, explanation of why the winner wins, optional amount with estimated rewards, comparisons, and warnings (caps, activation, membership, exclusions, network restrictions).
- **F6** History: the last 25 searches (SwiftData), with repeat searches that recalculate using the current wallet.
- **F7** Settings, sources and disclaimers (gear button on Pick).
- **F8** Polished, accessible design: empty states, helpful errors, animations, haptics, Dynamic Type, VoiceOver.

### Nice-to-have features (do NOT start until every must-have works)
MapKit nearby merchants, annual rewards calculator, remote catalog updates, Home Screen widget.

### Card catalog v1.0 (exactly these 10)
Chase Freedom Unlimited · American Express Blue Cash Everyday · Capital One Quicksilver · Bank of America Customized Cash Rewards · Discover it Cash Back · Wells Fargo Active Cash · Capital One Savor · Amazon Prime Visa · Costco Anywhere Visa by Citi · Chase Sapphire Preferred.

A curated, mainstream selection, not a statistical ranking. The catalog must be data-driven: adding a card must not require changing the engine.

## Navigation

Four tabs: **Pick** (default after onboarding) · **Wallet** · **Explore** · **History**. Settings opens from a gear button on Pick. See `wireframes/README.md` for the full map.

Pick priorities: a prominent merchant search with fast autocomplete, category tiles, recent searches, as few steps as possible, and an optional amount. Online vs in-store and the amount live on the results screen, not in an extra step.

## Design

Premium dark fintech aesthetic. Use native SwiftUI components with generous spacing, rounded cards, clean typography, subtle animations and haptics (`sensoryFeedback`). Avoid template-looking UI and clutter.

| Role | Hex |
|---|---|
| Main background | `#101C17` |
| Forest green (highlighted surfaces, e.g. best card) | `#102D25` |
| Graphite surfaces (default containers) | `#1A201E`, raised `#232A27`, border `#2E3833` |
| Lime green accent | `#B9F477` |
| Primary text | `#F5F7F2` |
| Secondary text | `#9DAFA3` (lightened from `#81978A` in Phase B for contrast, about 7:1) |
| Borders and dividers | `#354A3C` |

**Card art:** cards should look as close as possible to the real physical cards. Use official issuer artwork only if its use is clearly permitted; then bundle it locally and document the source and usage terms. Otherwise use stylized art with accurate colors and the product name, and no issuer logos. Never show real card numbers or cardholder information.

## Architecture (approved)

```
CardPick/App            entry point, tab view, onboarding gate
CardPick/Models         Codable catalog types + SwiftData models
CardPick/Data           cards.json, merchants.json, catalog loader
CardPick/Engine         RecommendationEngine (pure Swift, no SwiftUI/SwiftData)
CardPick/Features       Onboarding, Pick, Wallet, Explore, History, Settings
CardPick/DesignSystem   colors, typography, CardArtView, shared components
CardPickTests           Swift Testing: engine + catalog loading
```

- **Bundled JSON** (read-only): cards, reward rules, rotating schedules, merchants.
- **SwiftData**: `OwnedCard` (catalog card id + user settings) and `SearchHistoryEntry` (the search, not the result; keep 25).
- **`@AppStorage`**: onboarding completed.
- **Engine input**: purchase context (merchant or category, online or in store, optional amount), owned cards with settings, catalog, date (injected for testing). **Output**: ranked recommendations with the applied rule, effective %, estimated value, explanation and warnings.
- Use view models only where there is real logic. Keep the code simple enough to explain in a demo.

## Data accuracy rules

- Research rewards **only from official issuer websites** (browsing is permitted for this). Record source URLs and verification dates for every card.
- **Never guess** reward rates or merchant classifications. If something can't be verified, leave it out and say so.
- Points and miles: use documented, conservative, issuer-specific redemption values. Do not assume every point is worth 1¢.
- Model rotating categories plus activation, selectable categories, spending caps, merchant exclusions, online vs in-store differences, network restrictions and membership or eligibility requirements.
- Show cap warnings and label conditional estimates clearly. Always disclose that rewards are estimates and depend on issuer terms.
- Unknown merchants fall back to manual category selection.

## Technical decisions

- **Minimum iOS:** 17.0 (applied). iPhone in portrait and iPad in all orientations (iPad added in the final phase; wide screens use `readableContentWidth()`), dark appearance. Version 1.0.0.
- **Swift language mode:** Swift 5, with Xcode's newer default concurrency settings (default actor isolation, approachable concurrency) turned off.
- **Xcode compatibility:** the project file is in the Xcode 16 format (`project.pbxproj`, objectVersion 77) with strict project validation turned off.
  - It uses folder-synced groups: any file placed under `CardPick/` is automatically part of the app target, and JSON files become bundle resources.
  - Xcode 15 cannot open it, because folder-synced groups need Xcode 16.
  - Avoid iOS 18+ and iOS 26+ only APIs unless they are guarded with `if #available`. Check UI on both an iOS 17 and a current simulator.
- **Testing:** Swift Testing for unit tests (`CardPickTests`), XCTest for UI tests (`CardPickUITests`). UI tests launch with `-uiTesting` (in-memory store, onboarding reset); `-skipOnboarding` skips onboarding.
- **Dependencies:** none. Adding any requires approval.

Build and test (adjust the simulator name to an installed one):

```bash
xcodebuild -project CardPick.xcodeproj -scheme CardPick -destination 'platform=iOS Simulator,name=iPhone 18 Pro' build
```

```bash
xcodebuild -project CardPick.xcodeproj -scheme CardPick -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```

## University project requirements (mandatory)

General: an original app solving a meaningful, non-trivial problem; demonstrates what was learned in class; scope fits a solo developer; multiple screens and meaningful technical functionality. Attribute other people's work (SPM dependency files are enough for packages; copied or adapted tutorial code must cite its source in a comment; code from class needs no attribution).

All deliverables are submitted together at the end; the milestones are internal checkpoints. Keep every deliverable listed in the README checklist.

**Milestone 1 (Getting set up):** individual or group decision (individual) · GitHub project · link submitted to iLearn (Krish does this manually) · README with proposal and the developer's name · must-have and nice-to-have features · basic wireframes · scope appropriate for team size.

**Milestone 2 (Prototype):** hour estimate per feature · feature ownership and total workload (all Krish) · wireframes for every must-have · finalized must-haves (then committed to them) · **a working UI prototype of key parts, committed before full implementation**.

**Milestone 3 (Submission):** every committed must-have implemented · app completed and verified.

Keep the milestone checklist in `README.md` accurate. Never check an item before it is actually satisfied.

## Permanent development rules

- Act as an experienced iOS and product partner: suggest improvements, challenge overcomplication, flag risks and edge cases. Make minor implementation decisions independently; discuss major feature, architecture or design changes first.
- Work incrementally in small, manageable steps.
- Build and run relevant tests after each implementation step. Fix build errors before proceeding.
- Commit and push to GitHub after every small, verified working change.
- Use meaningful, accurate commit messages and the developer's existing Git identity.
- **Do not add Claude or AI co-author trailers** (or any AI attribution lines) to commit messages or PRs.
- Never force-push or rewrite Git history.
- Never commit secrets, credentials or unnecessary generated files.
- Do not introduce external dependencies without approval.
- Do not implement unrequested features.
- Keep the code clean, modular, maintainable and understandable for a university student.
- Explain completed changes in simple language so the developer can understand and demonstrate the code.
- Keep documentation accurate and keep the AI-assistance disclosure in `README.md` up to date.
- Never fabricate completed work, test results or milestone status. Never claim a feature is complete unless it is implemented and verified.
- Stop after completing the requested task and wait for the next instructions.
