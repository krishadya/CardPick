//
//  RecommendationText.swift
//  CardPick
//
//  The short texts that describe a recommendation's value.
//

import Foundation

/// Short texts describing a recommendation's value.
enum RecommendationText {
    /// "Earns ≈ $1.20 more than Active Cash" or "Earns 1 percentage point more than Active Cash".
    static func comparison(_ result: RecommendationResult) -> String? {
        guard let advantage = result.advantage, let next = result.nextBest else { return nil }
        if result.best?.estimatedReward != nil {
            return "Earns ≈\u{00A0}\(RewardFormat.currency(advantage)) more than \(next.card.name)"
        }
        let points = advantage.formatted(.number.precision(.fractionLength(0...2)))
        return "Earns \(points) percentage point\(advantage == 1 ? "" : "s") more than \(next.card.name)"
    }

    /// "≈ $2.53" with an amount, otherwise "3%".
    static func headline(_ recommendation: Recommendation) -> String {
        if let reward = recommendation.estimatedReward {
            return "≈\u{00A0}\(RewardFormat.currency(reward))"
        }
        return RewardFormat.percent(recommendation.effectivePercent)
    }

    /// "3% cash back" or "3x points · worth ≈ 3%".
    static func detail(_ recommendation: Recommendation) -> String {
        let card = recommendation.card
        let label = card.rateLabel(forRate: recommendation.earnRate)
        if card.program.kind == .points {
            return "\(label) · worth ≈\u{00A0}\(RewardFormat.percent(recommendation.effectivePercent))"
        }
        return label
    }
}
