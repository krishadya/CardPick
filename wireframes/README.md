# CardPick Wireframes

Wireframes for every must-have feature, drawn in the approved dark palette. They show layout, flow and content, not final visuals. In the finished app, Results shows the best card first and puts the online or in-store switch and the amount below it.

**All rates, amounts and card colors in these images are example values for layout only.** The finished app uses the verified card catalog and its own card designs. Card art here is a placeholder, with no issuer logos or official artwork.

| # | Screen | Covers |
|---|---|---|
| 01 | [Welcome and onboarding](01-onboarding.svg) | Welcome, how it works, privacy |
| 02 | [Initial card selection](02-card-selection.svg) | Select owned cards, card-specific quick setup, confirmation |
| 03 | [Pick (home)](03-pick.svg) | Search, category tiles, recent searches, empty-wallet state |
| 04 | [Merchant search and category selection](04-search-and-category.svg) | Autocomplete, unknown-merchant fallback, category correction |
| 05 | [Online vs in-store](05-online-vs-in-store.svg) | Purchase context switch and its effect on the winner |
| 06 | [Recommendation results](06-results.svg) | Ranked result with reason and warnings, network restriction |
| 07 | [Wallet](07-wallet.svg) | Owned cards, empty state |
| 08 | [Explore catalog](08-explore.svg) | Searchable catalog, filters, no-results state |
| 09 | [Card details and settings](09-card-detail-and-settings.svg) | Benefits, fees, sources, selectable-category setting |
| 10 | [History and repeat search](10-history.svg) | Last 25 searches, repeat with current wallet, empty state |
| 11 | [Settings, sources and disclaimers](11-settings-and-sources.svg) | Settings, data sources, disclaimer |

## Navigation map

```
First launch:  Welcome → How it works → Privacy → Select cards → Quick setup (if needed) → Pick

Tab bar:  Pick (default) | Wallet | Explore | History
  Pick     → Search / category tile / recent → Results → (category correction sheet)
           → ⚙ Settings → Sources, Point values, Privacy, Reset onboarding
  Wallet   → Card details → Card settings
  Explore  → Card details → Add to wallet
  History  → Results (recalculated with the current wallet)
```

## Previews

![Onboarding](01-onboarding.svg)
![Card selection](02-card-selection.svg)
![Pick](03-pick.svg)
![Search and category](04-search-and-category.svg)
![Online vs in-store](05-online-vs-in-store.svg)
![Results](06-results.svg)
![Wallet](07-wallet.svg)
![Explore](08-explore.svg)
![Card details and settings](09-card-detail-and-settings.svg)
![History](10-history.svg)
![Settings and sources](11-settings-and-sources.svg)
