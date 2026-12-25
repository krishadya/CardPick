# Data sources and accuracy

## Cards

The catalog has 25 cards, checked against official issuer websites: the first 10 on **December 15, 2026** and the 15 added in version 1.1 on **December 24, 2026**. Each card lists its source pages in the app (card details and Settings → Sources) and in `CardPick/Data/cards.json`.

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
| Chase Freedom Flex | creditcards.chase.com/cash-back-credit-cards/freedom/flex |
| Chase Sapphire Reserve | creditcards.chase.com/rewards-credit-cards/sapphire/reserve |
| Citi Double Cash | citi.com/credit-cards/citi-double-cash-credit-card |
| Citi Strata Premier | citi.com/credit-cards/citi-strata-premier-credit-card |
| American Express Gold Card | americanexpress.com/us/credit-cards/card/gold-card |
| American Express Blue Cash Preferred | americanexpress.com/us/credit-cards/card/blue-cash-preferred |
| American Express Platinum Card | americanexpress.com/us/credit-cards/card/platinum |
| Capital One Venture Rewards | capitalone.com/credit-cards/venture |
| Capital One Venture X | capitalone.com/credit-cards/venture-x |
| Wells Fargo Autograph | creditcards.wellsfargo.com/autograph-visa-credit-card |
| Bank of America Unlimited Cash Rewards | bankofamerica.com/credit-cards/products/unlimited-cash-back-credit-card |
| Bank of America Travel Rewards | bankofamerica.com/credit-cards/products/travel-rewards-credit-card |
| Apple Card | apple.com/apple-card |
| Target Circle Card Mastercard | target.com/circlecard |
| PayPal Cashback | paypal.com/us/digital-wallet/manage-money/paypal-cashback-mastercard |

Chase's rewards category FAQ and Costco's payment methods page (customerservice.costco.com, answer 719) were also used.

## Decisions and assumptions

- **Ongoing rewards only.** Welcome bonuses, intro APRs, Bank of America's first-year extra 3%, Discover's Cashback Match and the Prime card bonus are shown on the card page as intro offers and never used in recommendations. One limited-time earn rate is modeled with its end date: Sapphire Preferred's 5x on Lyft through September 30, 2027.
- **Points value.** Points are valued at an amount the issuer publishes, using the cash value where there is one. Travel redemptions can be worth more, but CardPick stays conservative. Cards that report cash back as points (Freedom Unlimited, Freedom Flex, Prime Visa, Double Cash) are treated as cash back.

  | Program | Value per point | Basis |
  |---|---|---|
  | Chase Ultimate Rewards | 1¢ | Cash value in Chase's rewards program agreements |
  | American Express Membership Rewards | 0.6¢ | Statement credit value ([Amex](https://www.americanexpress.com/en-us/credit-cards/credit-intel/american-express-points-value/)) |
  | Citi ThankYou (Strata Premier) | 0.5¢ | Cash value ([Citi](https://www.thankyou.com/pointsTransparency.htm)) |
  | Wells Fargo Rewards (Autograph) | 1¢ | Value used on Wells Fargo's card page |
  | Bank of America Travel Rewards | 1¢ | Statement credit toward travel and dining |
  | Capital One miles | 1¢ | Toward travel; no cash value is published on the card pages |

- **Card networks.** Capital One's [help page](https://www.capitalone.com/help-center/credit-cards/extended-warranty-benefits/) lists Venture under Discover, but cards may be issued on another network. The app tells users to check the logo before shopping at Costco.
- **Travel portals** (Chase Travel, Capital One Travel and Entertainment) are listed as benefits but not used for store purchases.
- **Bank of America Preferred Rewards bonuses** are not modeled, because they depend on the user's bank balances.
- **Discover's rotating categories** are entered for October–December 2026 and January–March 2027, the quarters Discover had announced. Later quarters show "coming soon" until the catalog is updated.
- **Cards left out.** Citi Custom Cash (closed to new applicants), U.S. Bank Cash+ (needs two chosen categories, which the app doesn't support) and airline or hotel cards (no published point value).
- **Chase Freedom Flex's rotating categories** are entered for October 2026 through June 2027.
- **Never guessed.** Anything that couldn't be verified on an official page was left out. For example, some benefits that appear on third-party sites aren't listed.

## Merchants

The catalog has 1,423 Bay Area-focused merchants with aliases, nicknames and common misspellings. A merchant's category reflects its main business; it is **not a confirmed merchant category code**. Issuers decide categories from codes that CardPick can't see.

Merchants that are commonly classified differently are marked "may vary" with an explanation, and users can always change the category. Examples: delivery apps, bakeries, EV charging, Clipper reloads, ticket resellers, off-price stores, convenience stores, gyms, and AI and software subscriptions.

Version 1.2 adds chains found across the Bay Area: groceries, pharmacies, gas, pet, office, fitness and fast food. Web searches helped spot closed chains and check the ones in doubt, but not every chain was checked one by one. A listed store may not have a location in every city.

It also adds 305 local places in San Francisco and on the Peninsula, 241 in the East Bay, 184 in the South Bay, 199 in the North Bay (Marin, Sonoma, Napa and Solano), and 206 mall and national chains such as H&M, Zara and Michaels. Most were checked by name against [OpenStreetMap](https://www.openstreetmap.org/copyright) and 2026 closure reports on December 25, 2026; places that couldn't be confirmed, or that had closed, were left out, including chains that are closing every store (Francesca's and The Children's Place). A few were confirmed by web results or a local "best of 2026" list instead. OpenStreetMap was only used to check that places exist. That doesn't prove a place is still open, and not every closure report could be read. Categories are CardPick's own, based on each place's main business.

New movie theaters, museums and attractions are also added to the exclusion list of Chase Freedom Flex's April to June 2027 live entertainment bonus, because Chase's page doesn't confirm them. A unit test checks this.

The list order matters: well-known chains come before local places, and stores that match a search equally well are shown in list order.

**Siri** learns the names of the first 300 stores in the list, which are the well-known chains, to stay under Apple's limit of about 1,000 spoken phrases. The rest can be found when Siri asks for the store, or in the Shortcuts app.

**Nearby stores** come from Apple Maps. A store CardPick knows uses its catalog entry; any other store gets a category from the kind of place Apple Maps says it is, which users can change.

## Card artwork

See [card-artwork.md](card-artwork.md).

## Known limitations

- Reward data is a snapshot from December 2026. Issuers change terms, and there are no remote updates (a deferred nice-to-have).
- Spending caps assume none of the cap has been used yet, because CardPick doesn't track spending.
- Merchant categories are educated guesses based on each merchant's main business, not issuer data.
- The detailed American Express terms page couldn't be loaded, so the exact definitions of "U.S. supermarkets" and "U.S. online retail" weren't verified. CardPick counts online purchases of goods as online retail and shows a condition note.
- Discover's categories from April 2027 on weren't announced yet.
