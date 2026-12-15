//
//  MerchantSearch.swift
//  CardPick
//
//  Fast, forgiving search over the bundled merchant list. It ignores case,
//  accents and punctuation, so "trader joes" finds "Trader Joe's". It also
//  checks each merchant's aliases ("TJ", "Mickey D's") and tolerates small
//  typos ("chipolte" finds Chipotle).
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

        // Small typos: allow one wrong letter in short queries, two in longer ones.
        let allowedTypos = compactQuery.count >= 8 ? 2 : (compactQuery.count >= 4 ? 1 : 0)
        guard allowedTypos > 0 else { return nil }
        let words = candidate.split(separator: " ").map(String.init) + [compactCandidate]
        for word in words {
            let start = String(word.prefix(compactQuery.count))
            if editDistance(start, compactQuery) <= allowedTypos {
                return 4
            }
        }
        return nil
    }

    /// The number of single-letter insertions, deletions, substitutions or swaps of
    /// two neighboring letters needed to turn one string into the other
    /// (the "optimal string alignment" version of Levenshtein distance).
    static func editDistance(_ lhs: String, _ rhs: String) -> Int {
        let a = Array(lhs), b = Array(rhs)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var d = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 0...a.count { d[i][0] = i }
        for j in 0...b.count { d[0][j] = j }
        for i in 1...a.count {
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                d[i][j] = min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost)
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] {
                    d[i][j] = min(d[i][j], d[i - 2][j - 2] + 1)
                }
            }
        }
        return d[a.count][b.count]
    }
}
