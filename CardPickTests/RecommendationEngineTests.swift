//
//  RecommendationEngineTests.swift
//  CardPickTests
//
//  Tests the recommendation engine with small made-up test cards, so the tests
//  don't change when the real catalog data is updated.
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

    static let storeCard = Fixtures.card(
        id: "store", name: "Store Card", network: .visa, baseRate: 1,
        rules: [Fixtures.rule("amazon-5", rate: 5, categories: [], merchantIDs: ["amazon"], requiresMembership: true)],
        membership: "Amazon Prime")

    static let excludesWholeFoods = Fixtures.card(
        id: "no-wfm", name: "No WFM", network: .visa, baseRate: 1,
        rules: [Fixtures.rule("grocery-4", rate: 4, categories: [.groceries], excludedMerchantIDs: ["whole-foods"])])

    private func wallet(_ cards: CardProduct..., settings: CardSettings = .standard) -> [WalletCard] {
        cards.map { WalletCard(product: $0, settings: settings) }
    }

    // MARK: - Ranking

    @Test func categoryBonusWins() {
        let context = PurchaseContext(merchant: Fixtures.traderJoes, category: .groceries, channel: .inStore)
        let result = engine.recommend(for: context, wallet: wallet(Self.flatTwo, Self.grocery))
        #expect(result.best?.card.id == "grocery")
        #expect(result.best?.effectivePercent == 3)
        #expect(result.best?.reason == "Grocery Plus grocery-3")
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
        let result = engine.recommend(for: context, wallet: wallet(Self.grocery))
        #expect(result.best?.appliedRule == nil)
        #expect(result.best?.earnRate == 1)
    }

    @Test func ruleBelowBaseRateIsIgnored() {
        let weakRule = Fixtures.card(id: "weak", name: "Weak", network: .visa, baseRate: 2,
                                     rules: [Fixtures.rule("weak-1.5", rate: 1.5, categories: [.groceries])])
        let context = PurchaseContext(merchant: nil, category: .groceries, channel: .inStore)
        let recommendation = engine.evaluate(WalletCard(product: weakRule, settings: .standard), context: context)
        #expect(recommendation.appliedRule == nil)
        #expect(recommendation.earnRate == 2)
    }

    // MARK: - Online vs in store

    @Test func onlineOnlyRuleDoesNotApplyInStore() {
        let inStore = PurchaseContext(merchant: Fixtures.target, category: .superstore, channel: .inStore)
        #expect(engine.recommend(for: inStore, wallet: wallet(Self.flatTwo, Self.grocery)).best?.card.id == "flat-two")

        let online = PurchaseContext(merchant: Fixtures.target, category: .superstore, channel: .online)
        let result = engine.recommend(for: online, wallet: wallet(Self.flatTwo, Self.grocery))
        #expect(result.best?.card.id == "grocery")
        #expect(result.best?.appliedRule?.id == "online-3")
    }

    // MARK: - Network restrictions

    @Test func unacceptedNetworkIsExcludedInStore() {
        let context = PurchaseContext(merchant: Fixtures.costco, category: .warehouseClub, channel: .inStore)
        let result = engine.recommend(for: context, wallet: wallet(Self.flatTwo, Self.grocery))
        #expect(result.ranked.map(\.card.id) == ["flat-two"])
        #expect(result.excluded.map(\.card.id) == ["grocery"])
        #expect(result.excluded.first?.reason == "Costco stores accept only Visa credit cards")
    }

    @Test func networkRestrictionDoesNotApplyOnline() {
        let context = PurchaseContext(merchant: Fixtures.costco, category: .warehouseClub, channel: .online)
        let result = engine.recommend(for: context, wallet: wallet(Self.flatTwo, Self.grocery))
        #expect(result.excluded.isEmpty)
        #expect(result.ranked.count == 2)
    }

    // MARK: - Membership and exclusions

    @Test func membershipRuleNeedsMembership() {
        let context = PurchaseContext(merchant: Fixtures.amazon, category: .onlineShopping, channel: .online)

        let member = engine.recommend(for: context, wallet: wallet(Self.storeCard))
        #expect(member.best?.effectivePercent == 5)

        let noMembership = CardSettings(selectedCategory: nil, rotatingActivated: false, hasMembership: false)
        let nonMember = engine.recommend(for: context, wallet: wallet(Self.storeCard, settings: noMembership))
        #expect(nonMember.best?.effectivePercent == 1)
    }

    @Test func excludedMerchantDoesNotGetBonus() {
        let wholeFoods = PurchaseContext(merchant: Fixtures.wholeFoods, category: .groceries, channel: .inStore)
        #expect(engine.recommend(for: wholeFoods, wallet: wallet(Self.excludesWholeFoods)).best?.earnRate == 1)

        let traderJoes = PurchaseContext(merchant: Fixtures.traderJoes, category: .groceries, channel: .inStore)
        #expect(engine.recommend(for: traderJoes, wallet: wallet(Self.excludesWholeFoods)).best?.earnRate == 4)
    }

    // MARK: - Amounts and warnings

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
    }

    // MARK: - Edge cases

    @Test func emptyWalletGivesEmptyResult() {
        let context = PurchaseContext(merchant: nil, category: .dining, channel: .inStore)
        let result = engine.recommend(for: context, wallet: [])
        #expect(result.best == nil)
        #expect(result.excluded.isEmpty)
    }

    @Test func tiesPreferFewerWarningsThenName() {
        // Both earn 3% on groceries, but Grocery Plus has a cap warning.
        let uncapped = Fixtures.card(id: "uncapped", name: "Zeta Grocery", network: .visa, baseRate: 1,
                                     rules: [Fixtures.rule("g3", rate: 3, categories: [.groceries])])
        let context = PurchaseContext(merchant: nil, category: .groceries, channel: .inStore)
        let result = engine.recommend(for: context, wallet: wallet(Self.grocery, uncapped))
        #expect(result.ranked.map(\.card.id) == ["uncapped", "grocery"])
        #expect(result.isTie)

        let alpha = Fixtures.card(id: "a", name: "Alpha", network: .visa, baseRate: 2)
        let beta = Fixtures.card(id: "b", name: "Beta", network: .visa, baseRate: 2)
        let byName = engine.recommend(for: context, wallet: wallet(beta, alpha))
        #expect(byName.ranked.map(\.card.id) == ["a", "b"])
    }

    @Test func bundledPrototypeDataGivesSensibleGroceryPick() {
        // A light integration check that the real JSON works with the engine.
        let store = CatalogStore()
        let cards = store.cards.map { WalletCard(product: $0, settings: .standard) }
        let context = PurchaseContext(merchant: store.merchant(id: "trader-joes"), category: .groceries, channel: .inStore)
        let result = engine.recommend(for: context, wallet: cards)
        #expect(result.ranked.count == cards.count)
        #expect(result.best?.effectivePercent ?? 0 >= result.others.first?.effectivePercent ?? 0)
    }
}

// MARK: - Fixture builders

enum Fixtures {
    static let art = CardArtStyle(gradient: ["#000000", "#FFFFFF"], pattern: .none, patternColor: "#FFFFFF",
                                  patternOpacity: 0, foreground: "#FFFFFF", issuerWordmark: "TEST",
                                  issuerStyle: .boldSans, nameStyle: .boldSans, namePlacement: .bottom)

    static func card(id: String, name: String, network: CardNetwork, baseRate: Double,
                     kind: RewardProgram.Kind = .cashBack, centsPerPoint: Double = 1,
                     rules: [RewardRule] = [], membership: String? = nil) -> CardProduct {
        CardProduct(id: id, name: name, issuer: "Test Bank", network: network, annualFee: 0,
                    program: RewardProgram(kind: kind, name: "Test", centsPerPoint: centsPerPoint),
                    baseRate: baseRate, baseRateDescription: "Base rate",
                    rules: rules.map { rule in
                        var copy = rule
                        copy.title = "\(name) \(rule.id)"
                        return copy
                    },
                    benefits: [], restrictions: [], membership: membership, art: art,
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
                         onlineOnly: Bool = false, networks: [CardNetwork]? = nil) -> Merchant {
        Merchant(id: id, name: name, aliases: [], category: category, categoryConfidence: .typical,
                 onlineOnly: onlineOnly, inStoreNetworks: networks, note: nil)
    }

    static let traderJoes = merchant("trader-joes", "Trader Joe's", .groceries)
    static let wholeFoods = merchant("whole-foods", "Whole Foods Market", .groceries)
    static let target = merchant("target", "Target", .superstore)
    static let costco = merchant("costco", "Costco", .warehouseClub, networks: [.visa])
    static let amazon = merchant("amazon", "Amazon", .onlineShopping, onlineOnly: true)
}
