//
//  MerchantSearch.swift
//  CardPick
//
//  Fast, forgiving search over the bundled merchant list. It ignores case,
//  accents and punctuation, so "trader joes" finds "Trader Joe's".
//

import Foundation

enum MerchantSearch {
    /// Returns the best matches for `query`, best first.
    static func results(for query: String, in merchants: [Merchant], limit: Int = 8) -> [Merchant] {
        let normalizedQuery = normalize(query)
        guard !normalizedQuery.isEmpty else { return [] }

        let scored: [(merchant: Merchant, score: Int)] = merchants.compactMap { merchant in
            let names = [merchant.name] + merchant.aliases
            let bestScore = names.compactMap { score(candidate: normalize($0), query: normalizedQuery) }.min()
            return bestScore.map { (merchant, $0) }
        }

        return scored
            .sorted { lhs, rhs in
                lhs.score != rhs.score ? lhs.score < rhs.score : lhs.merchant.name < rhs.merchant.name
            }
            .prefix(limit)
            .map(\.merchant)
    }

    /// Lowercases, removes accents and apostrophes, and turns other punctuation into spaces.
    static func normalize(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US"))
        var result = ""
        for character in folded {
            if character.isLetter || character.isNumber {
                result.append(character)
            } else if character == "'" || character == "\u{2019}" {
                continue
            } else {
                result.append(" ")
            }
        }
        return result.split(separator: " ").joined(separator: " ")
    }

    /// Lower scores are better matches. Returns nil when the candidate doesn't match.
    private static func score(candidate: String, query: String) -> Int? {
        if candidate == query { return 0 }
        if candidate.hasPrefix(query) { return 1 }
        if candidate.split(separator: " ").contains(where: { $0.hasPrefix(query) }) { return 2 }

        // "innout" should still find "in n out".
        let compactCandidate = candidate.replacingOccurrences(of: " ", with: "")
        let compactQuery = query.replacingOccurrences(of: " ", with: "")
        if compactCandidate.hasPrefix(compactQuery) { return 2 }

        if candidate.contains(query) { return 3 }
        return nil
    }
}
