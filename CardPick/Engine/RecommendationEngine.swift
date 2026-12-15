//
//  RecommendationEngine.swift
//  CardPick
//
//  Ranks the user's cards for a purchase. This is plain Swift with no UI code,
//  so it is easy to test. All card-specific knowledge lives in the catalog data,
//  which means new cards can be added without changing this file.
//
//  How it works, for each card in the wallet:
//   1. Skip the card if the merchant doesn't accept its network (for example Visa-only stores).
//   2. Find the bonus rules that apply to this purchase (category or merchant,
//      in store or online, membership, merchant exclusions).
//   3. Use the best applying rule, or the base rate if no rule beats it.
//   4. Convert the rate to an effective percent (points × cents per point).
//   5. Add warnings such as spending caps, and estimate the reward if an amount was given.
//  Then sort: highest effective percent first, then fewer warnings, then name.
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

    // MARK: - Steps

    /// Returns a reason if the card can't be used at this merchant.
    func acceptanceProblem(for card: CardProduct, context: PurchaseContext) -> String? {
        guard context.channel == .inStore,
              let merchant = context.merchant,
              let networks = merchant.inStoreNetworks,
              !networks.contains(card.network) else {
            return nil
        }
        let accepted = networks.map(\.displayName).formatted(.list(type: .or))
        return "\(merchant.name) stores accept only \(accepted) credit cards"
    }

    /// Works out what one card earns for the purchase.
    func evaluate(_ walletCard: WalletCard, context: PurchaseContext) -> Recommendation {
        let card = walletCard.product

        let bestRule = card.rules
            .filter { Self.rule($0, appliesTo: context, settings: walletCard.settings) }
            .max { $0.rate < $1.rate }
        // A rule only matters if it beats the base rate.
        let appliedRule = bestRule.flatMap { $0.rate > card.baseRate ? $0 : nil }

        let earnRate = appliedRule?.rate ?? card.baseRate
        let effectivePercent = card.effectivePercent(forRate: earnRate)
        let estimatedReward = context.amount.map { $0 * effectivePercent / 100 }

        return Recommendation(card: card,
                              appliedRule: appliedRule,
                              earnRate: earnRate,
                              effectivePercent: effectivePercent,
                              estimatedReward: estimatedReward,
                              reason: appliedRule?.title ?? card.baseRateDescription,
                              warnings: warnings(for: appliedRule, card: card, context: context))
    }

    private func warnings(for rule: RewardRule?, card: CardProduct, context: PurchaseContext) -> [RecommendationWarning] {
        guard let rule, let cap = rule.cap else { return [] }

        var warnings = [RecommendationWarning(
            kind: .spendingCap,
            message: "\(card.shortRateLabel(forRate: rule.rate)) applies up to \(RewardFormat.wholeCurrency(cap.amount)) per \(cap.period.rawValue), then \(card.shortRateLabel(forRate: cap.rateAfterCap))"
        )]
        if let amount = context.amount, amount > cap.amount {
            warnings.append(RecommendationWarning(
                kind: .amountAboveCap,
                message: "This amount is above the cap, so part of it earns less than shown"
            ))
        }
        return warnings
    }

    // MARK: - Rules

    /// True if a bonus rule applies to the purchase.
    static func rule(_ rule: RewardRule, appliesTo context: PurchaseContext, settings: CardSettings) -> Bool {
        if let merchantID = context.merchant?.id, rule.excludedMerchantIDs?.contains(merchantID) == true {
            return false
        }
        if let channels = rule.channels, !channels.contains(context.channel) {
            return false
        }
        if rule.requiresMembership == true, !settings.hasMembership {
            return false
        }
        let matchesMerchant = context.merchant.map { rule.merchantIDs?.contains($0.id) == true } ?? false
        return matchesMerchant || rule.categories.contains(context.category)
    }

    // MARK: - Ranking

    static func isRankedHigher(_ lhs: Recommendation, _ rhs: Recommendation) -> Bool {
        if !sameValue(lhs.effectivePercent, rhs.effectivePercent) {
            return lhs.effectivePercent > rhs.effectivePercent
        }
        if lhs.warnings.count != rhs.warnings.count {
            return lhs.warnings.count < rhs.warnings.count
        }
        return lhs.card.fullName < rhs.card.fullName
    }

    /// Compares percents while ignoring tiny floating-point differences.
    static func sameValue(_ lhs: Double, _ rhs: Double) -> Bool {
        abs(lhs - rhs) < 0.0001
    }
}
