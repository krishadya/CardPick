# Data sources and accuracy

## Cards

All 10 cards were checked against official issuer websites on **December 15, 2026**. Each card lists its source pages in the app (card details and Settings → Sources) and in `CardPick/Data/cards.json`.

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

Chase's rewards category FAQ and Costco's payment methods page (customerservice.costco.com, answer 719) were also used.

## Decisions and assumptions

- **Ongoing rewards only.** Welcome bonuses, intro APRs, Bank of America's first-year extra 3%, Discover's Cashback Match and the Prime card bonus are shown on the card page as intro offers and never used in recommendations. One limited-time earn rate is modeled with its end date: Sapphire Preferred's 5x on Lyft through September 30, 2027.
- **Points value.** Sapphire Preferred points are valued at 1¢, the cash value stated in Chase's rewards program agreement. Travel transfers can be worth more, but CardPick stays conservative. Cards that report cash back as points (Freedom Unlimited, Prime Visa) are treated as cash back.
- **Travel portals** (Chase Travel, Capital One Travel and Entertainment) are listed as benefits but not used for store purchases.
- **Bank of America Preferred Rewards bonuses** are not modeled, because they depend on the user's bank balances.
- **Discover's rotating categories** are entered for October–December 2026 and January–March 2027, the quarters Discover had announced. Later quarters show "coming soon" until the catalog is updated.
- **Never guessed.** Anything that couldn't be verified on an official page was left out. For example, some benefits that appear on third-party sites aren't listed.

## Merchants

The catalog has 178 Bay Area-focused merchants with aliases, nicknames and common misspellings. A merchant's category reflects its main business; it is **not a confirmed merchant category code**. Issuers decide categories from codes that CardPick can't see.

Merchants that are commonly classified differently are marked "may vary" with an explanation, and users can always change the category. Examples: delivery apps, bakeries, EV charging, Clipper reloads, ticket resellers, off-price stores, and AI and software subscriptions.

## Card artwork

See [card-artwork.md](card-artwork.md).

## Known limitations

- Reward data is a snapshot from December 15, 2026. Issuers change terms, and there are no remote updates (a deferred nice-to-have).
- Spending caps assume none of the cap has been used yet, because CardPick doesn't track spending.
- Merchant categories are educated guesses based on each merchant's main business, not issuer data.
- The detailed American Express terms page couldn't be loaded, so the exact definitions of "U.S. supermarkets" and "U.S. online retail" weren't verified. CardPick counts online purchases of goods as online retail and shows a condition note.
- Discover's categories from April 2027 on weren't announced yet.
