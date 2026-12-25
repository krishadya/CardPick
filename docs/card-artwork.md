# Card artwork

CardPick draws every card in code (`CardPick/DesignSystem/CardArtView.swift` and `CardPatternView.swift`) from the `art` section of each card in `CardPick/Data/cards.json`. No issuer artwork, logos, photos or card numbers are bundled or copied.

## Why the cards are stylized recreations

The issuers' card images are trademarked marketing assets, and their websites don't grant permission to reuse them in an app. So CardPick recreates each card's recognizable features: background colors and gradient, the main pattern, where the issuer name and product name are printed, the chip color, and whether the network appears on the front. Issuer names are written as plain text instead of logos. Portraits, emblems and logo symbols (the Chase octagon, the Amex centurion, the Bank of America flag, the Amazon smile, the Costco logo) are left out on purpose.

## References

On December 15, 2026, each design was compared with the card image on the issuer's official product page. The images were viewed for reference only.

| Card | Reference page | Features recreated |
|---|---|---|
| Chase Freedom Unlimited | creditcards.chase.com/cash-back-credit-cards/freedom/unlimited | Deep navy, cyan light streak, "freedom" with green "UNLIMITED", silver chip, Visa |
| American Express Blue Cash Everyday | americanexpress.com/us/credit-cards/card/blue-cash-everyday | Vivid blue with a light glow on the left, "AMERICAN EXPRESS" top right, silver chip, no product name |
| Capital One Quicksilver | capitalone.com/credit-cards/quicksilver | Slate gradient lightening downward, "Capital One" top right, spaced "QUICKSILVER" under the chip |
| Bank of America Customized Cash Rewards | bankofamerica.com/credit-cards/products/cash-back-credit-card | Bright red with sweeping bands, centered "BANK OF AMERICA", Visa |
| Discover it Cash Back | discover.com/credit-cards/cash-back/it-card.html | Light blue brushed metal, "DISCOVER it" across the middle (default design; Discover offers other designs) |
| Wells Fargo Active Cash | creditcards.wellsfargo.com/active-cash-credit-card | Silver with a red diagonal sweep and a yellow line, "WELLS FARGO" and "ACTIVE CASH" on top, Visa |
| Capital One Savor | capitalone.com/credit-cards/savor | Red-to-copper gradient, "Capital One" top right, spaced "SAVOR" under the chip |
| Prime Visa | creditcards.chase.com/cash-back-credit-cards/amazon-prime-rewards | Dark navy brushed finish, blue "prime" top right, Visa |
| Costco Anywhere Visa by Citi | citi.com/credit-cards/view-all-credit-cards | Black with silver guilloche lines and red marks on the edge, "citi" top left, Visa |
| Chase Sapphire Preferred | creditcards.chase.com/rewards-credit-cards/sapphire/preferred | Near-black navy with a blue glow and crossing light lines, "SAPPHIRE PREFERRED", no network on the front |

### Added in version 1.1

These follow the same rules: recognizable colors and printed text only, with no logos, portraits or emblems.

| Card | Features recreated |
|---|---|
| Chase Freedom Flex | Blue with a cyan light streak, "freedom FLEX" |
| Chase Sapphire Reserve | Deep navy with fine lines, "SAPPHIRE RESERVE", no network on the front |
| Citi Double Cash | Blue-to-green gradient, "citi", "DOUBLE CASH" |
| Citi Strata Premier | Graphite with fine silver lines, "Strata Premier" |
| American Express Gold | Brushed gold, "AMERICAN EXPRESS" |
| American Express Blue Cash Preferred | Dark navy with a light glow, "AMERICAN EXPRESS" |
| American Express Platinum | Brushed silver, "AMERICAN EXPRESS" |
| Capital One Venture | Navy with soft bands, "VENTURE" |
| Capital One Venture X | Dark blue with a teal glow, "VENTURE X" |
| Wells Fargo Autograph | Purple-to-red sweep, "AUTOGRAPH" |
| Bank of America Unlimited Cash Rewards | Silver with sweeping bands |
| Bank of America Travel Rewards | Blue with sweeping bands |
| Apple Card | Plain white, "Apple Card" as text |
| Target Circle Card | Red, "circle card" |
| PayPal Cashback Mastercard | Navy with a blue glow, "PayPal" as text |

## Adding or updating a design

Change the card's `art` values in `cards.json`; no Swift code is needed unless a new pattern is required. Optional fields such as `wordmarkPosition`, `printedName`, `printedSubtitle`, `glow`, `chip` and `showsNetwork` are documented in `CardPick/Models/CardArtStyle.swift`.
