//
//  RecommendationEngineTests.swift
//  CardPickTests
//
//  Tests the recommendation engine with small made-up test cards, so the tests
//  don't change when the real catalog data is updated. A few tests at the end
//  check the real bundled catalog against rules confirmed on issuer websites.
//

import Foundation
import Testing
@testable import CardPick

@Suite("Recommendation engine")
struct RecommendationEngineTests {
    let engine = RecommendationEngine()

    // MARK: - Test cards

    static let flatTwo = Fixtures.card(id: "flat-two", name: "Flat Two", network: .visa, baseRate: 2)

    static let grocery = Fixtures.card(
        id: "grocery", name: "Grocery Plus", network: .amex, baseRate: 1,
        rules: [
            Fixtures.rule("grocery-3", rate: 3, categories: [.groceries],
                          cap: SpendingCap(amount: 6000, period: .year, rateAfterCap: 1)),
            Fixtures.rule("online-3", rate: 3, categories: [.onlineShopping, .superstore], channels: [.online]),
        ])

    static let diningPoints = Fixtures.card(
        id: "dining-points", name: "Dining Points", network: .visa, baseRate: 1.5,
        kind: .points, centsPerPoint: 1.0,
        rules: [Fixtures.rule("dining-3x", rate: 3, categories: [.dining])])

    static let storeCard: CardProduct = {
        var rule = Fixtures.rule("amazon-5", rate: 5, categories: [], merchantIDs: ["amazon"], requiresMembership: true)
        rule.rateWithoutMembership = 3
        return Fixtures.card(id: "store", name: "Store Card", network: .visa, baseRate: 1, rules: [rule],
                             membership: CardMembership(name: "Prime", affectsRewards: true, note: ""))
    }()

    static let excludesWholeFoods = Fixtures.card(
        id: "no-wfm", name: "No WFM", network: .visa, baseRate: 1,
        rules: [Fixtures.rule("grocery-4", rate: 4, categories: [.groceries], excludedMerchantIDs: ["whole-foods"])])

    static let chooser: CardProduct = {
        var gas = Fixtures.rule("choice-gas", rate: 3, categories: [.gas])
        gas.choiceID = "gas"
        var dining = Fixtures.rule("choice-dining", rate: 3, categories: [.dining])
        dining.choiceID = "dining"
        var online = Fixtures.rule("choice-online", rate: 3, categories: [], channels: [.online])
        online.choiceID = "online"
        online.appliesToAllCategories = true
        online.excludedCategories = [.utilities]
        var card = Fixtures.card(id: "chooser", name: "Chooser", network: .visa, baseRate: 1, rules: [gas, dining, online])
        card.choices = [RewardChoice(id: "gas", title: "Gas"), RewardChoice(id: "dining", title: "Dining"),
                        RewardChoice(id: "online", title: "Online")]
        card.defaultChoiceID = "gas"
        return card
    }()

    static let rotator: CardProduct = {
        var card = Fixtures.card(id: "rotator", name: "Rotator", network: .discover, baseRate: 1)
        card.rotating = RotatingProgram(
            rate: 5, cap: SpendingCap(amount: 1500, period: .quarter, rateAfterCap: 1), requiresActivation: true,
            periods: [RotatingPeriod(id: "q4", title: "Oct–Dec 2026", start: "2026-10-01", end: "2026-12-31",
                                     categoryTitle: "Restaurants", categories: [.dining],
                                     excludedMerchantIDs: ["whole-foods"], note: nil)],
            upcomingNote: nil)
        return card
    }()

    private func wallet(_ cards: CardProduct..., settings: CardSettings = .standard) -> [WalletCard] {
        cards.map { WalletCard(product: $0, settings: settings) }
    }

    private static func day(_ text: String) -> Date {
        CatalogDate.date(text)!.addingTimeInterval(12 * 60 * 60)
    }

    // MARK: - Ranking

    @Test func categoryBonusWins() {
        let context = PurchaseContext(merchant: Fixtures.traderJoes, category: .groceries, channel: .inStore)
        let result = engine.recommend(for: context, wallet: wallet(Self.flatTwo, Self.grocery))
        #expect(result.best?.card.id == "grocery")
        #expect(result.best?.effectivePercent == 3)
        #expect(result.best?.reason == "Grocery Plus grocery-3")
        #expect(result.best?.isBaseRate == false)
        #expect(result.others.map(\.card.id) == ["flat-two"])
    }

    @Test func pointsAreValuedUsingCentsPerPoint() {
        let context = PurchaseContext(merchant: nil, category: .dining, channel: .inStore)
        let result = engine.recommend(for: context, wallet: wallet(Self.flatTwo, Self.diningPoints))
        #expect(result.best?.card.id == "dining-points")
        #expect(result.best?.earnRate == 3)
        #expect(result.best?.effectivePercent == 3)

        let premiumPoints = Fixtures.card(id: "premium", name: "Premium", network: .visa, baseRate: 2,
                                          kind: .points, centsPerPoint: 1.25)
        let premium = engine.evaluate(WalletCard(product: premiumPoints, settings: .standard), context: context)
        #expect(abs(premium.effectivePercent - 2.5) < 0.0001)
    }

    @Test func baseRateUsedWhenNoRuleApplies() {
        let context = PurchaseContext(merchant: nil, category: .travel, channel: .inStore)
        let best = engine.recommend(for: context, wallet: wallet(Self.grocery)).best
        #expect(best?.isBaseRate == true)
        #expect(best?.isConditional == false)
        #expect(best?.earnRate == 1)
    }

    @Test func ruleBelowBaseRateIsIgnored() {
        let weakRule = Fixtures.card(id: "weak", name: "Weak", network: .visa, baseRate: 2,
                                     rules: [Fixtures.rule("weak-1.5", rate: 1.5, categories: [.groceries])])
        let context = PurchaseContext(merchant: nil, category: .groceries, channel: .inStore)
        let recommendation = engine.evaluate(WalletCard(product: weakRule, settings: .standard), context: context)
        #expect(recommendation.isBaseRate)
        #expect(recommendation.earnRate == 2)
    }

    @Test func oneCardWalletStillGetsARecommendation() {
        let context = PurchaseContext(merchant: nil, category: .gas, channel: .inStore)
        let result = engine.recommend(for: context, wallet: wallet(Self.flatTwo))
        #expect(result.best?.card.id == "flat-two")
        #expect(result.others.isEmpty)
        #expect(result.advantage == nil)
        #expect(!result.isTie)
    }

    // MARK: - Online vs in store

    @Test func onlineOnlyRuleDoesNotApplyInStore() {
        let inStore = PurchaseContext(merchant: Fixtures.target, category: .superstore, channel: .inStore)
        #expect(engine.recommend(for: inStore, wallet: wallet(Self.flatTwo, Self.grocery)).best?.card.id == "flat-two")

        let online = PurchaseContext(merchant: Fixtures.target, category: .superstore, channel: .online)
        let result = engine.recommend(for: online, wallet: wallet(Self.flatTwo, Self.grocery))
        #expect(result.best?.card.id == "grocery")
        #expect(result.best?.reason == "Grocery Plus online-3")
    }

    // MARK: - Network restrictions

    @Test func unacceptedNetworkIsExcludedInStore() {
        let context = PurchaseContext(merchant: Fixtures.costco, category: .warehouseClub, channel: .inStore)
        let result = engine.recommend(for: context, wallet: wallet(Self.flatTwo, Self.grocery))
        #expect(result.ranked.map(\.card.id) == ["flat-two"])
        #expect(result.excluded.map(\.card.id) == ["grocery"])
        #expect(result.excluded.first?.reason == "Costco accepts only Visa credit cards in store")
    }

    @Test func onlineNetworkRulesAreSeparate() {
        let context = PurchaseContext(merchant: Fixtures.costco, category: .warehouseClub, channel: .online)
        let mastercard = Fixtures.card(id: "mc", name: "MC", network: .mastercard, baseRate: 1)
        let result = engine.recommend(for: context, wallet: wallet(Self.flatTwo, Self.grocery, mastercard))
        #expect(result.excluded.map(\.card.id) == ["grocery"])
        #expect(result.excluded.first?.reason == "Costco accepts only Visa or Mastercard credit cards online")
        #expect(Set(result.ranked.map(\.card.id)) == ["flat-two", "mc"])
    }

    @Test func noUsableCardsWhenEveryNetworkIsRejected() {
        let context = PurchaseContext(merchant: Fixtures.costco, category: .warehouseClub, channel: .inStore)
        let result = engine.recommend(for: context, wallet: wallet(Self.grocery, Self.rotator))
        #expect(result.best == nil)
        #expect(result.excluded.count == 2)
    }

    // MARK: - Membership and exclusions

    @Test func membershipRuleFallsBackWithoutMembership() throws {
        let context = PurchaseContext(merchant: Fixtures.amazon, category: .onlineShopping, channel: .online)

        let member = try #require(engine.recommend(for: context, wallet: wallet(Self.storeCard)).best)
        #expect(member.effectivePercent == 5)
        #expect(member.tips.isEmpty)

        let noMembership = CardSettings(selectedChoiceID: nil, activatedPeriodIDs: [], hasMembership: false)
        let nonMember = try #require(engine.recommend(for: context, wallet: wallet(Self.storeCard, settings: noMembership)).best)
        #expect(nonMember.effectivePercent == 3)
        #expect(nonMember.tips.count == 1, "Should suggest that Prime would earn more")
    }

    @Test func excludedMerchantDoesNotGetBonus() {
        let wholeFoods = PurchaseContext(merchant: Fixtures.wholeFoods, category: .groceries, channel: .inStore)
        #expect(engine.recommend(for: wholeFoods, wallet: wallet(Self.excludesWholeFoods)).best?.earnRate == 1)

        let traderJoes = PurchaseContext(merchant: Fixtures.traderJoes, category: .groceries, channel: .inStore)
        #expect(engine.recommend(for: traderJoes, wallet: wallet(Self.excludesWholeFoods)).best?.earnRate == 4)
    }

    // MARK: - Selectable categories

    @Test func selectableCategoryUsesDefaultChoice() {
        let gas = PurchaseContext(merchant: nil, category: .gas, channel: .inStore)
        #expect(engine.recommend(for: gas, wallet: wallet(Self.chooser)).best?.earnRate == 3)

        let dining = PurchaseContext(merchant: nil, category: .dining, channel: .inStore)
        #expect(engine.recommend(for: dining, wallet: wallet(Self.chooser)).best?.earnRate == 1)
    }

    @Test func selectableCategoryFollowsUserChoice() {
        let diningChoice = CardSettings(selectedChoiceID: "dining", activatedPeriodIDs: [], hasMembership: true)
        let dining = PurchaseContext(merchant: nil, category: .dining, channel: .inStore)
        #expect(engine.recommend(for: dining, wallet: wallet(Self.chooser, settings: diningChoice)).best?.earnRate == 3)

        let gas = PurchaseContext(merchant: nil, category: .gas, channel: .inStore)
        #expect(engine.recommend(for: gas, wallet: wallet(Self.chooser, settings: diningChoice)).best?.earnRate == 1)
    }

    @Test func allCategoriesRuleRespectsExclusionsAndChannel() {
        let onlineChoice = CardSettings(selectedChoiceID: "online", activatedPeriodIDs: [], hasMembership: true)
        let card = wallet(Self.chooser, settings: onlineChoice)
        #expect(engine.recommend(for: PurchaseContext(merchant: nil, category: .shopping, channel: .online), wallet: card).best?.earnRate == 3)
        #expect(engine.recommend(for: PurchaseContext(merchant: nil, category: .shopping, channel: .inStore), wallet: card).best?.earnRate == 1)
        #expect(engine.recommend(for: PurchaseContext(merchant: nil, category: .utilities, channel: .online), wallet: card).best?.earnRate == 1)
    }

    // MARK: - Rotating categories

    @Test func rotatingCategoryNeedsActivation() throws {
        let context = PurchaseContext(merchant: nil, category: .dining, channel: .inStore, date: Self.day("2026-12-15"))

        let notActivated = try #require(engine.recommend(for: context, wallet: wallet(Self.rotator)).best)
        #expect(notActivated.earnRate == 1)
        #expect(notActivated.tips.count == 1, "Should suggest activating")

        let activated = CardSettings(selectedChoiceID: nil, activatedPeriodIDs: ["q4"], hasMembership: true)
        let best = try #require(engine.recommend(for: context, wallet: wallet(Self.rotator, settings: activated)).best)
        #expect(best.earnRate == 5)
        #expect(best.isConditional)
        #expect(best.warnings.contains { $0.kind == .spendingCap })
    }

    @Test func rotatingCategoryOnlyAppliesDuringItsPeriod() {
        let activated = CardSettings(selectedChoiceID: nil, activatedPeriodIDs: ["q4"], hasMembership: true)
        let lastDay = PurchaseContext(merchant: nil, category: .dining, channel: .inStore, date: Self.day("2026-12-31"))
        let nextQuarter = PurchaseContext(merchant: nil, category: .dining, channel: .inStore, date: Self.day("2027-01-02"))
        let before = PurchaseContext(merchant: nil, category: .dining, channel: .inStore, date: Self.day("2026-09-30"))
        #expect(engine.recommend(for: lastDay, wallet: wallet(Self.rotator, settings: activated)).best?.earnRate == 5)
        #expect(engine.recommend(for: nextQuarter, wallet: wallet(Self.rotator, settings: activated)).best?.earnRate == 1)
        #expect(engine.recommend(for: before, wallet: wallet(Self.rotator, settings: activated)).best?.earnRate == 1)
    }

    @Test func rotatingExclusionsAreRespected() {
        let activated = CardSettings(selectedChoiceID: nil, activatedPeriodIDs: ["q4"], hasMembership: true)
        let excluded = PurchaseContext(merchant: Fixtures.wholeFoods, category: .dining, channel: .inStore, date: Self.day("2026-11-01"))
        #expect(engine.recommend(for: excluded, wallet: wallet(Self.rotator, settings: activated)).best?.earnRate == 1)
    }

    // MARK: - Limited-time offers

    @Test func limitedTimeRuleExpires() {
        var promo = Fixtures.rule("promo", rate: 5, categories: [.transit])
        promo.validUntil = "2027-09-30"
        let card = Fixtures.card(id: "promo", name: "Promo", network: .visa, baseRate: 1, rules: [promo])

        let during = PurchaseContext(merchant: nil, category: .transit, channel: .inStore, date: Self.day("2027-09-30"))
        let duringBest = engine.recommend(for: during, wallet: wallet(card)).best
        #expect(duringBest?.earnRate == 5)
        #expect(duringBest?.warnings.contains { $0.kind == .limitedTime } == true)

        let after = PurchaseContext(merchant: nil, category: .transit, channel: .inStore, date: Self.day("2027-10-01"))
        #expect(engine.recommend(for: after, wallet: wallet(card)).best?.earnRate == 1)
    }

    // MARK: - Amounts, caps and comparisons

    @Test func estimatesRewardForAmount() throws {
        let context = PurchaseContext(merchant: nil, category: .groceries, channel: .inStore, amount: 84.20)
        let best = try #require(engine.recommend(for: context, wallet: wallet(Self.grocery)).best)
        #expect(abs((best.estimatedReward ?? 0) - 2.526) < 0.0001)
    }

    @Test func noAmountMeansNoEstimate() {
        let context = PurchaseContext(merchant: nil, category: .groceries, channel: .inStore)
        #expect(engine.recommend(for: context, wallet: wallet(Self.grocery)).best?.estimatedReward == nil)
    }

    @Test func capWarningsAreShown() throws {
        let normal = PurchaseContext(merchant: nil, category: .groceries, channel: .inStore, amount: 100)
        let best = try #require(engine.recommend(for: normal, wallet: wallet(Self.grocery)).best)
        #expect(best.warnings.map(\.kind) == [.spendingCap])

        let large = PurchaseContext(merchant: nil, category: .groceries, channel: .inStore, amount: 7000)
        let largeBest = try #require(engine.recommend(for: large, wallet: wallet(Self.grocery)).best)
        #expect(largeBest.warnings.map(\.kind) == [.spendingCap, .amountAboveCap])
        // $6,000 at 3% plus $1,000 at 1%.
        #expect(abs((largeBest.estimatedReward ?? 0) - 190) < 0.0001)
    }

    @Test func capCanChangeTheWinnerForLargeAmounts() {
        let smallCap = Fixtures.card(id: "small-cap", name: "Small Cap", network: .visa, baseRate: 1,
                                     rules: [Fixtures.rule("g5", rate: 5, categories: [.groceries],
                                                           cap: SpendingCap(amount: 100, period: .quarter, rateAfterCap: 1))])
        let small = PurchaseContext(merchant: nil, category: .groceries, channel: .inStore, amount: 50)
        #expect(engine.recommend(for: small, wallet: wallet(smallCap, Self.flatTwo)).best?.card.id == "small-cap")

        // $100 at 5% + $900 at 1% = $14, less than $20 at a flat 2%.
        let large = PurchaseContext(merchant: nil, category: .groceries, channel: .inStore, amount: 1000)
        #expect(engine.recommend(for: large, wallet: wallet(smallCap, Self.flatTwo)).best?.card.id == "flat-two")
    }

    @Test func advantageOverNextBestCard() throws {
        let percent = PurchaseContext(merchant: nil, category: .dining, channel: .inStore)
        let result = engine.recommend(for: percent, wallet: wallet(Self.flatTwo, Self.diningPoints, Self.grocery))
        #expect(result.nextBest?.card.id == "flat-two")
        #expect(abs((result.advantage ?? 0) - 1) < 0.0001)

        let dollars = PurchaseContext(merchant: nil, category: .dining, channel: .inStore, amount: 50)
        let withAmount = engine.recommend(for: dollars, wallet: wallet(Self.flatTwo, Self.diningPoints))
        #expect(abs((withAmount.advantage ?? 0) - 0.5) < 0.0001)
    }

    // MARK: - Ties

    @Test func tiesPreferFewerWarningsThenName() {
        // Both earn 3% on groceries, but Grocery Plus has a cap warning.
        let uncapped = Fixtures.card(id: "uncapped", name: "Zeta Grocery", network: .visa, baseRate: 1,
                                     rules: [Fixtures.rule("g3", rate: 3, categories: [.groceries])])
        let context = PurchaseContext(merchant: nil, category: .groceries, channel: .inStore)
        let result = engine.recommend(for: context, wallet: wallet(Self.grocery, uncapped))
        #expect(result.ranked.map(\.card.id) == ["uncapped", "grocery"])
        #expect(result.isTie)
        #expect(result.advantage == nil)

        let alpha = Fixtures.card(id: "a", name: "Alpha", network: .visa, baseRate: 2)
        let beta = Fixtures.card(id: "b", name: "Beta", network: .visa, baseRate: 2)
        let byName = engine.recommend(for: context, wallet: wallet(beta, alpha))
        #expect(byName.ranked.map(\.card.id) == ["a", "b"])
    }

    @Test func threeWayTieListsEveryTiedCard() {
        let a = Fixtures.card(id: "a", name: "Alpha", network: .visa, baseRate: 2)
        let b = Fixtures.card(id: "b", name: "Beta", network: .visa, baseRate: 2)
        let c = Fixtures.card(id: "c", name: "Gamma", network: .visa, baseRate: 2)
        let d = Fixtures.card(id: "d", name: "Delta", network: .visa, baseRate: 1)
        let context = PurchaseContext(merchant: nil, category: .other, channel: .inStore)
        let result = engine.recommend(for: context, wallet: wallet(a, b, c, d))
        #expect(result.tiedWithBest.map(\.card.id) == ["b", "c"])
        #expect(result.nextBest?.card.id == "d")
    }

    // MARK: - Conditional rates

    @Test func uncertainClassificationIsFlagged() throws {
        var bakery = Fixtures.merchant("bakery", "Bakery", .dining)
        bakery.categoryConfidence = .mayVary
        let context = PurchaseContext(merchant: bakery, category: .dining, channel: .inStore)
        let best = try #require(engine.recommend(for: context, wallet: wallet(Self.diningPoints)).best)
        #expect(best.isConditional)
        #expect(best.warnings.contains { $0.kind == .categoryMayVary })

        // A guaranteed base rate doesn't depend on the classification.
        let flat = try #require(engine.recommend(for: context, wallet: wallet(Self.flatTwo)).best)
        #expect(!flat.isConditional)
    }

    // MARK: - Edge cases

    @Test func emptyWalletGivesEmptyResult() {
        let context = PurchaseContext(merchant: nil, category: .dining, channel: .inStore)
        let result = engine.recommend(for: context, wallet: [])
        #expect(result.best == nil)
        #expect(result.excluded.isEmpty)
        #expect(result.advantage == nil)
    }
}

// MARK: - Real catalog checks

/// Checks the bundled catalog against rules confirmed on the issuers' websites (December 2026).
@Suite("Bundled catalog recommendations")
struct BundledCatalogRecommendationTests {
    let store = CatalogStore()
    let engine = RecommendationEngine()
    let december = CatalogDate.date("2026-12-15")!.addingTimeInterval(12 * 60 * 60)

    private func allCards(_ settings: CardSettings = .standard) -> [WalletCard] {
        store.cards.map { WalletCard(product: $0, settings: settings) }
    }

    private func best(_ merchantID: String, channel: PurchaseChannel, wallet: [WalletCard]) -> Recommendation? {
        let merchant = store.merchant(id: merchantID)!
        let context = PurchaseContext(merchant: merchant, category: merchant.category, channel: channel, date: december)
        return engine.recommend(for: context, wallet: wallet).best
    }

    private func card(_ id: String, _ settings: CardSettings = .standard) -> [WalletCard] {
        [WalletCard(product: store.card(id: id)!, settings: settings)]
    }

    @Test func costcoWarehouseExcludesNonVisaCards() {
        let costco = store.merchant(id: "costco")!
        let context = PurchaseContext(merchant: costco, category: .warehouseClub, channel: .inStore, date: december)
        let result = engine.recommend(for: context, wallet: allCards())
        #expect(result.ranked.allSatisfy { $0.card.network == .visa })
        #expect(Set(result.excluded.map(\.card.network)) == [.amex, .mastercard, .discover])
        // Four Visa cards earn 2% here: the Costco card at Costco, Active Cash and
        // Venture X on everything, and Customized Cash at wholesale clubs.
        #expect(result.best?.effectivePercent == 2)
        let tied = Set(([result.best] + result.tiedWithBest).compactMap { $0?.card.id })
        #expect(tied == ["costco-anywhere-visa", "wells-fargo-active-cash", "bofa-customized-cash",
                         "capital-one-venture-x"])
    }

    @Test func costcoGasEarnsFivePercentOnCostcoCard() {
        #expect(best("costco-gas", channel: .inStore, wallet: allCards())?.card.id == "costco-anywhere-visa")
        #expect(best("costco-gas", channel: .inStore, wallet: allCards())?.earnRate == 5)
    }

    @Test func primeVisaDependsOnMembership() {
        #expect(best("amazon", channel: .online, wallet: card("amazon-prime-visa"))?.earnRate == 5)
        let noPrime = CardSettings(selectedChoiceID: nil, activatedPeriodIDs: [], hasMembership: false)
        #expect(best("amazon", channel: .online, wallet: card("amazon-prime-visa", noPrime))?.earnRate == 3)
        #expect(best("whole-foods", channel: .inStore, wallet: card("amazon-prime-visa"))?.earnRate == 5)
    }

    @Test func streamingListsAreRespected() {
        #expect(best("netflix", channel: .online, wallet: card("chase-sapphire-preferred"))?.earnRate == 3)
        #expect(best("crunchyroll", channel: .online, wallet: card("chase-sapphire-preferred"))?.earnRate == 1)
        #expect(best("netflix", channel: .online, wallet: card("capital-one-savor"))?.earnRate == 3)
        #expect(best("prime-video", channel: .online, wallet: card("capital-one-savor"))?.earnRate == 1)
    }

    @Test func discoverQ4RestaurantsNeedActivation() {
        #expect(best("chipotle", channel: .inStore, wallet: card("discover-it-cash-back"))?.earnRate == 1)
        let activated = CardSettings(selectedChoiceID: nil, activatedPeriodIDs: ["2026-q4"], hasMembership: true)
        #expect(best("chipotle", channel: .inStore, wallet: card("discover-it-cash-back", activated))?.earnRate == 5)
    }

    @Test func bofaDefaultsToGas() {
        #expect(best("chevron", channel: .inStore, wallet: card("bofa-customized-cash"))?.earnRate == 3)
        #expect(best("safeway", channel: .inStore, wallet: card("bofa-customized-cash"))?.earnRate == 2)
        #expect(best("walmart", channel: .inStore, wallet: card("bofa-customized-cash"))?.earnRate == 1)
    }

    @Test func diningPicksAThreePercentCard() {
        let result = best("mcdonalds", channel: .inStore, wallet: allCards())
        #expect(result?.effectivePercent == 3)
    }

    @Test func blueCashEverydayOnlineRetailNeedsOnline() {
        #expect(best("target", channel: .online, wallet: card("amex-blue-cash-everyday"))?.earnRate == 3)
        #expect(best("target", channel: .inStore, wallet: card("amex-blue-cash-everyday"))?.earnRate == 1)
    }

    // MARK: Cards added in version 1.1

    @Test func amexAndCitiPointsUseTheirLowerCashValues() {
        let gold = best("chipotle", channel: .inStore, wallet: card("amex-gold"))
        #expect(gold?.earnRate == 4)
        #expect(abs((gold?.effectivePercent ?? 0) - 2.4) < 0.0001)
        #expect(best("chipotle", channel: .inStore, wallet: card("citi-strata-premier"))?.effectivePercent == 1.5)
    }

    @Test func blueCashPreferredLeadsAtSupermarkets() {
        #expect(best("safeway", channel: .inStore, wallet: allCards())?.card.id == "amex-blue-cash-preferred")
        #expect(best("safeway", channel: .inStore, wallet: allCards())?.earnRate == 6)
    }

    @Test func appleCardNeedsApplePayOutsideApple() {
        #expect(best("apple-store", channel: .inStore, wallet: card("apple-card"))?.earnRate == 3)
        let nike = best("nike", channel: .inStore, wallet: card("apple-card"))
        #expect(nike?.earnRate == 3)
        #expect(nike?.isConditional == true)
        let safeway = best("safeway", channel: .inStore, wallet: card("apple-card"))
        #expect(safeway?.earnRate == 2)
        #expect(safeway?.isConditional == true)
    }

    @Test func payPalRateIsOnlineOnly() {
        #expect(best("nike", channel: .online, wallet: card("paypal-cashback-mastercard"))?.earnRate == 3)
        #expect(best("nike", channel: .inStore, wallet: card("paypal-cashback-mastercard"))?.earnRate == 1.5)
        #expect(best("amazon", channel: .online, wallet: card("paypal-cashback-mastercard"))?.earnRate == 1.5)
    }

    @Test func freedomFlexRotatingNeedsActivation() {
        let activated = CardSettings(selectedChoiceID: nil, activatedPeriodIDs: ["2026-q4"], hasMembership: true)
        #expect(best("safeway", channel: .inStore, wallet: card("chase-freedom-flex"))?.earnRate == 1)
        #expect(best("safeway", channel: .inStore, wallet: card("chase-freedom-flex", activated))?.earnRate == 5)
        #expect(best("target", channel: .inStore, wallet: card("chase-freedom-flex", activated))?.earnRate == 1)
    }

    @Test func merchantSpecificRatesOnNewCards() {
        #expect(best("target", channel: .inStore, wallet: allCards())?.card.id == "target-circle-card")
        #expect(best("verizon", channel: .online, wallet: card("wells-fargo-autograph"))?.earnRate == 3)
        #expect(best("pge", channel: .online, wallet: card("wells-fargo-autograph"))?.earnRate == 1)
        #expect(best("united", channel: .online, wallet: card("chase-sapphire-reserve"))?.earnRate == 4)
        #expect(best("expedia", channel: .online, wallet: card("chase-sapphire-reserve"))?.earnRate == 1)
    }
}

// MARK: - Fixture builders

enum Fixtures {
    static let art = CardArtStyle(gradient: ["#000000", "#FFFFFF"], pattern: .none, patternColor: "#FFFFFF",
                                  patternOpacity: 0, foreground: "#FFFFFF", issuerWordmark: "TEST",
                                  issuerStyle: .boldSans, nameStyle: .boldSans, namePlacement: .bottom)

    static func card(id: String, name: String, network: CardNetwork, baseRate: Double,
                     kind: RewardProgram.Kind = .cashBack, centsPerPoint: Double = 1,
                     rules: [RewardRule] = [], membership: CardMembership? = nil) -> CardProduct {
        CardProduct(id: id, name: name, issuer: "Test Bank", network: network, annualFee: 0,
                    program: RewardProgram(kind: kind, name: "Test", centsPerPoint: centsPerPoint),
                    baseRate: baseRate, baseRateDescription: "Base rate",
                    rules: rules.map { rule in
                        var copy = rule
                        copy.title = "\(name) \(rule.id)"
                        return copy
                    },
                    membership: membership, introOffers: [], benefits: [], restrictions: [], art: art,
                    sources: [], dataStatus: .prototype, verifiedOn: nil)
    }

    static func rule(_ id: String, rate: Double, categories: [SpendCategory], channels: [PurchaseChannel]? = nil,
                     merchantIDs: [String]? = nil, excludedMerchantIDs: [String]? = nil,
                     requiresMembership: Bool? = nil, cap: SpendingCap? = nil) -> RewardRule {
        RewardRule(id: id, title: id, rate: rate, categories: categories, channels: channels,
                   merchantIDs: merchantIDs, excludedMerchantIDs: excludedMerchantIDs,
                   requiresMembership: requiresMembership, cap: cap)
    }

    static func merchant(_ id: String, _ name: String, _ category: SpendCategory,
                         onlineOnly: Bool = false, networks: [CardNetwork]? = nil,
                         onlineNetworks: [CardNetwork]? = nil) -> Merchant {
        Merchant(id: id, name: name, aliases: [], category: category, categoryConfidence: .typical,
                 onlineOnly: onlineOnly, inStoreNetworks: networks, onlineNetworks: onlineNetworks, note: nil)
    }

    static let traderJoes = merchant("trader-joes", "Trader Joe's", .groceries)
    static let wholeFoods = merchant("whole-foods", "Whole Foods Market", .groceries)
    static let target = merchant("target", "Target", .superstore)
    static let costco = merchant("costco", "Costco", .warehouseClub, networks: [.visa], onlineNetworks: [.visa, .mastercard])
    static let amazon = merchant("amazon", "Amazon", .onlineShopping, onlineOnly: true)
}
