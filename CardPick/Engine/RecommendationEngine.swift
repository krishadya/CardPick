//
//  RecommendationEngine.swift
//  CardPick
//
//  Ranks the user's cards for a purchase. This is plain Swift with no UI code,
//  so it is easy to test. All card-specific knowledge lives in the catalog data,
//  which means new cards can be added without changing this file.
//
//  How it works, for each card in the wallet:
//   1. Skip the card if the merchant doesn't accept its network for this
//      channel (for example, Costco warehouses take only Visa credit cards).
//   2. Collect every way the card could earn on this purchase ("offers"):
//      the base rate, each matching bonus rule, and this quarter's rotating
//      category. Rules check category or merchant, in store or online,
//      membership, the user's chosen category, exclusions and end dates.
//   3. Use the offer worth the most. With an amount, spending caps are applied.
//   4. Convert points to an effective percent (points × cents per point).
//   5. Add notes: caps, conditions, "category may vary" and tips such as
//      "activate this quarter's 5%".
//  Then sort: most valuable first, then fewer warnings, then name.
//

import Foundation

struct RecommendationEngine {

    func recommend(for context: PurchaseContext, wallet: [WalletCard]) -> RecommendationResult {
        var ranked: [Recommendation] = []
        var excluded: [ExcludedCard] = []

        for walletCard in wallet {
            if let reason = acceptanceProblem(for: walletCard.product, context: context) {
                excluded.append(ExcludedCard(card: walletCard.product, reason: reason))
            } else {
                ranked.append(evaluate(walletCard, context: context))
            }
        }

        ranked.sort(by: Self.isRankedHigher)
        return RecommendationResult(ranked: ranked, excluded: excluded)
    }

    // MARK: - Acceptance

    /// Returns a reason if the card can't be used at this merchant.
    func acceptanceProblem(for card: CardProduct, context: PurchaseContext) -> String? {
        guard let merchant = context.merchant,
              let networks = merchant.acceptedNetworks(for: context.channel),
              !networks.contains(card.network) else {
            return nil
        }
        let accepted = networks.map(\.displayName).formatted(.list(type: .or))
        let place = context.channel == .inStore ? "in store" : "online"
        return "\(merchant.name) accepts only \(accepted) credit cards \(place)"
    }

    // MARK: - Evaluating one card

    /// One way a card could earn on this purchase.
    private struct Offer {
        var title: String
        var rate: Double
        var cap: SpendingCap?
        var isBase: Bool
        var isMerchantSpecific: Bool
        var notes: [RecommendationNote]
    }

    /// Works out what one card earns for the purchase.
    func evaluate(_ walletCard: WalletCard, context: PurchaseContext) -> Recommendation {
        let card = walletCard.product
        let settings = walletCard.settings
        /// Suggestions, each with the rate the card would earn if the user followed it.
        var tips: [(note: RecommendationNote, rate: Double)] = []

        var offers = [Offer(title: card.baseRateDescription, rate: card.baseRate, cap: nil,
                            isBase: true, isMerchantSpecific: false, notes: [])]

        for rule in card.rules where Self.rule(rule, matches: context, card: card, settings: settings) {
            let needsMembership = rule.requiresMembership == true && !settings.hasMembership
            if needsMembership {
                if let fallback = rule.rateWithoutMembership {
                    var offer = offer(for: rule, context: context)
                    offer.rate = fallback
                    offer.title = "\(card.shortRateLabel(forRate: fallback)) without \(card.membership?.name ?? "membership") (\(rule.title))"
                    offers.append(offer)
                }
                tips.append((RecommendationNote(
                    kind: .tip,
                    message: "With \(card.membership?.name ?? "the membership"), this card earns \(card.shortRateLabel(forRate: rule.rate)) here"),
                             rule.rate))
            } else {
                offers.append(offer(for: rule, context: context))
            }
        }

        if let rotating = card.rotating, let period = rotating.period(on: context.date),
           period.categories.contains(context.category),
           !(context.merchant.map { period.excludedMerchantIDs?.contains($0.id) == true } ?? false) {
            let activated = !rotating.requiresActivation || settings.activatedPeriodIDs.contains(period.id)
            if activated {
                var notes = [RecommendationNote(kind: .condition,
                                                message: "\(period.categoryTitle) earn \(card.shortRateLabel(forRate: rotating.rate)) through \(CatalogDate.display(period.end))")]
                if let note = period.note {
                    notes.append(RecommendationNote(kind: .condition, message: note))
                }
                offers.append(Offer(title: "\(card.shortRateLabel(forRate: rotating.rate)) on \(period.categoryTitle) (\(period.title))",
                                    rate: rotating.rate, cap: rotating.cap, isBase: false,
                                    isMerchantSpecific: false, notes: notes))
            } else {
                tips.append((RecommendationNote(
                    kind: .tip,
                    message: "Activate \(period.title) to earn \(card.shortRateLabel(forRate: rotating.rate)) on \(period.categoryTitle)"),
                             rotating.rate))
            }
        }

        let best = offers.max { value(of: $0, card: card, amount: context.amount) < value(of: $1, card: card, amount: context.amount) }!
        let effectivePercent = card.effectivePercent(forRate: best.rate)

        var notes = best.notes
        if !best.isBase && !best.isMerchantSpecific,
           let merchant = context.merchant,
           merchant.categoryConfidence == .mayVary,
           context.category == merchant.category {
            notes.append(RecommendationNote(
                kind: .categoryMayVary,
                message: "The bonus depends on how \(merchant.name) classifies the purchase"))
        }
        if let cap = best.cap {
            notes.append(capNote(cap, rate: best.rate, card: card))
            if let amount = context.amount, amount > cap.amount {
                notes.append(RecommendationNote(
                    kind: .amountAboveCap,
                    message: "Only the first \(RewardFormat.wholeCurrency(cap.amount)) earns \(card.shortRateLabel(forRate: best.rate)); the estimate includes the lower rate for the rest"))
            }
        }
        // Only suggest settings changes that would beat what the card earns now.
        notes += tips.filter { $0.rate > best.rate }.map(\.note)

        return Recommendation(card: card,
                              reason: best.title,
                              isBaseRate: best.isBase,
                              earnRate: best.rate,
                              effectivePercent: effectivePercent,
                              estimatedReward: context.amount.map { reward(for: $0, offer: best, card: card) },
                              notes: notes)
    }

    private func offer(for rule: RewardRule, context: PurchaseContext) -> Offer {
        var notes: [RecommendationNote] = []
        if let note = rule.conditionNote {
            notes.append(RecommendationNote(kind: .condition, message: note))
        }
        if let validUntil = rule.validUntil {
            notes.append(RecommendationNote(kind: .limitedTime,
                                            message: "Limited-time offer through \(CatalogDate.display(validUntil))"))
        }
        let isMerchantSpecific = context.merchant.map { rule.merchantIDs?.contains($0.id) == true } ?? false
        return Offer(title: rule.title, rate: rule.rate, cap: rule.cap, isBase: false,
                     isMerchantSpecific: isMerchantSpecific, notes: notes)
    }

    private func capNote(_ cap: SpendingCap, rate: Double, card: CardProduct) -> RecommendationNote {
        var message = "\(card.shortRateLabel(forRate: rate)) applies to the first \(RewardFormat.wholeCurrency(cap.amount)) per \(cap.period.displayName)"
        if let shared = cap.sharedWith {
            message += " (\(shared))"
        }
        message += ", then \(card.shortRateLabel(forRate: cap.rateAfterCap))"
        return RecommendationNote(kind: .spendingCap, message: message)
    }

    /// The dollars (with an amount) or percent (without) an offer is worth, used to pick the best offer.
    private func value(of offer: Offer, card: CardProduct, amount: Double?) -> Double {
        if let amount {
            return reward(for: amount, offer: offer, card: card)
        }
        return card.effectivePercent(forRate: offer.rate)
    }

    /// Estimated reward in dollars, assuming none of the cap has been used yet this period.
    private func reward(for amount: Double, offer: Offer, card: CardProduct) -> Double {
        guard let cap = offer.cap, amount > cap.amount else {
            return amount * card.effectivePercent(forRate: offer.rate) / 100
        }
        let bonusPart = cap.amount * card.effectivePercent(forRate: offer.rate) / 100
        let restPart = (amount - cap.amount) * card.effectivePercent(forRate: cap.rateAfterCap) / 100
        return bonusPart + restPart
    }

    // MARK: - Rules

    /// True if a bonus rule applies to the purchase (ignoring membership, which
    /// `evaluate` handles so it can fall back to a lower rate).
    static func rule(_ rule: RewardRule, matches context: PurchaseContext, card: CardProduct, settings: CardSettings) -> Bool {
        if let choiceID = rule.choiceID, choiceID != (settings.selectedChoiceID ?? card.defaultChoiceID) {
            return false
        }
        if let validUntil = rule.validUntil, !CatalogDate.isOnOrBefore(context.date, validUntil) {
            return false
        }
        if let merchantID = context.merchant?.id, rule.excludedMerchantIDs?.contains(merchantID) == true {
            return false
        }
        if let channels = rule.channels, !channels.contains(context.channel) {
            return false
        }
        if let merchantID = context.merchant?.id, rule.merchantIDs?.contains(merchantID) == true {
            return true
        }
        if rule.appliesToAllCategories == true {
            return rule.excludedCategories?.contains(context.category) != true
        }
        return rule.categories.contains(context.category)
    }

    // MARK: - Ranking

    static func isRankedHigher(_ lhs: Recommendation, _ rhs: Recommendation) -> Bool {
        if !sameValue(lhs.rankingValue, rhs.rankingValue) {
            return lhs.rankingValue > rhs.rankingValue
        }
        if lhs.warnings.count != rhs.warnings.count {
            return lhs.warnings.count < rhs.warnings.count
        }
        return lhs.card.fullName < rhs.card.fullName
    }

    /// Compares values while ignoring tiny floating-point differences.
    static func sameValue(_ lhs: Double, _ rhs: Double) -> Bool {
        abs(lhs - rhs) < 0.0001
    }
}
