//
//  RewardFormat.swift
//  CardPick
//
//  Turns numbers into the short labels shown throughout the app,
//  such as "3%", "1.5x points" and "$2.53".
//

import Foundation

enum RewardFormat {
    /// "3%" or "1.5%".
    static func percent(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2))) + "%"
    }

    /// "3x" or "1.5x".
    static func multiplier(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2))) + "x"
    }

    /// "$2.53".
    static func currency(_ value: Double) -> String {
        value.formatted(.currency(code: "USD"))
    }

    /// "$95" for whole-dollar amounts such as annual fees.
    static func wholeCurrency(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }
}

extension CardProduct {
    var annualFeeText: String {
        annualFee == 0 ? "No annual fee" : "\(RewardFormat.wholeCurrency(annualFee)) annual fee"
    }

    /// "3% cash back" or "3x points".
    func rateLabel(forRate rate: Double) -> String {
        switch program.kind {
        case .cashBack: return "\(RewardFormat.percent(rate)) cash back"
        case .points: return "\(RewardFormat.multiplier(rate)) points"
        }
    }

    /// "3%" for cash back or "3x" for points, for compact layouts.
    func shortRateLabel(forRate rate: Double) -> String {
        switch program.kind {
        case .cashBack: return RewardFormat.percent(rate)
        case .points: return RewardFormat.multiplier(rate)
        }
    }

    /// "Chase · Visa · No annual fee", without repeating the issuer when it is also the network.
    var detailSubtitle: String {
        var parts = [issuer]
        if network.displayName != issuer {
            parts.append(network.displayName)
        }
        parts.append(annualFeeText)
        return parts.joined(separator: " · ")
    }

    /// The range of effective returns, for example "1%–3% back".
    var rewardRangeText: String {
        let low = effectivePercent(forRate: baseRate)
        let high = bestEffectivePercent
        if low == high {
            return "\(RewardFormat.percent(low)) on everything"
        }
        // The invisible word joiners (U+2060) keep the range together on one line.
        return "\(RewardFormat.percent(low))\u{2060}–\u{2060}\(RewardFormat.percent(high)) back"
    }

    /// One line for catalog rows: "No annual fee · 1%–3% back".
    var summaryText: String {
        "\(annualFeeText) · \(rewardRangeText)"
    }

    /// Where the card earns the most, for example "Best for groceries, online shopping and gas".
    var bestForText: String {
        // Limited-time offers don't describe what the card is best for.
        let ongoingRules = rules.filter { $0.validUntil == nil }
        let topRate = ongoingRules.map(\.rate).max() ?? 0
        guard topRate > baseRate else { return baseRateDescription }
        let labels = ongoingRules
            .filter { $0.rate == topRate }
            .flatMap { rule -> [String] in
                if let label = rule.shortLabel { return [label] }
                if rule.choiceID != nil { return ["a category you choose"] }
                // An online-only rule reads as "online shopping" rather than listing its categories.
                if rule.channels == [.online] { return ["online shopping"] }
                return rule.categories.map { $0 == .evCharging ? "EV charging" : $0.displayName.lowercased() }
            }
            .reduce(into: [String]()) { result, label in
                if !result.contains(label) { result.append(label) }
            }
        guard !labels.isEmpty else { return baseRateDescription }
        // Keep it short: the card details list every rule.
        return "Best for " + labels.prefix(3).formatted(.list(type: .and))
    }
}
