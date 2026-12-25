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
    /// The merchants with their names already cleaned up, so each keystroke only compares text.
    struct Index {
        private let entries: [(merchant: Merchant, names: [SearchableName])]

        init(_ merchants: [Merchant]) {
            entries = merchants.map { merchant in
                (merchant, ([merchant.name] + merchant.aliases).map { SearchableName(normalize($0)) })
            }
        }

        /// Returns the best matches for `query`, best first.
        func results(for query: String, limit: Int = 8) -> [Merchant] {
            let normalizedQuery = normalize(query)
            guard !normalizedQuery.isEmpty else { return [] }
            let compactQuery = normalizedQuery.replacingOccurrences(of: " ", with: "")

            let scored: [(merchant: Merchant, score: Int, position: Int)] = entries.enumerated().compactMap { position, entry in
                let bestScore = entry.names.compactMap {
                    score(candidate: $0, query: normalizedQuery, compactQuery: compactQuery)
                }.min()
                return bestScore.map { (entry.merchant, $0, position) }
            }

            // The list starts with the best-known stores, so they win ties: "market"
            // shows Whole Foods Market before a small local market.
            return scored
                .sorted { lhs, rhs in
                    lhs.score != rhs.score ? lhs.score < rhs.score : lhs.position < rhs.position
                }
                .prefix(limit)
                .map(\.merchant)
        }
    }

    /// A cleaned-up name, split the ways the search compares it.
    fileprivate struct SearchableName {
        let text: String
        /// Without spaces, so "innout" still finds "in n out".
        let compact: String
        let words: [String]
        /// The letters of each word and of the compact name, for the typo check.
        let typoCandidates: [(letters: [Character], mask: UInt64)]

        init(_ text: String) {
            self.text = text
            compact = text.replacingOccurrences(of: " ", with: "")
            words = text.split(separator: " ").map(String.init)
            typoCandidates = (words + [compact]).map { (Array($0), letterMask($0)) }
        }
    }

    /// Searches a list once. Use an `Index` to search the same list many times.
    static func results(for query: String, in merchants: [Merchant], limit: Int = 8) -> [Merchant] {
        Index(merchants).results(for: query, limit: limit)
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
    private static func score(candidate: SearchableName, query: String, compactQuery: String) -> Int? {
        if candidate.text == query { return 0 }
        if candidate.text.hasPrefix(query) { return 1 }
        if candidate.words.contains(where: { $0.hasPrefix(query) }) { return 2 }
        if candidate.compact.hasPrefix(compactQuery) { return 2 }
        if candidate.text.contains(query) { return 3 }

        // Small typos: allow one wrong letter in short queries, two in longer ones.
        let letters = Array(compactQuery)
        let allowedTypos = letters.count >= 8 ? 2 : (letters.count >= 4 ? 1 : 0)
        guard allowedTypos > 0 else { return nil }
        // A missing letter ("petsmrt") means the name is one letter longer than the query.
        let extraLetters = letters.count >= 5 ? 1 : 0
        let queryMask = letterMask(compactQuery)
        var fewestTypos: Int?
        for (word, mask) in candidate.typoCandidates where word.count + allowedTypos >= letters.count {
            // Every typed letter that isn't in the word at all is a typo, which rules out most words at once.
            guard (queryMask & ~mask).nonzeroBitCount <= allowedTypos else { continue }
            for length in letters.count...(letters.count + extraLetters) {
                if let count = typos(between: Array(word.prefix(length)), and: letters, limit: allowedTypos) {
                    fewestTypos = min(count, fewestTypos ?? count)
                }
            }
        }
        // The closest spelling wins: "starbcks" is Starbucks, not Stacks.
        return fewestTypos.map { 3 + $0 }
    }

    /// Which letters and digits a text contains, one bit each.
    private static func letterMask(_ text: String) -> UInt64 {
        text.utf8.reduce(0) { mask, byte in
            switch byte {
            case UInt8(ascii: "a")...UInt8(ascii: "z"): return mask | 1 << UInt64(byte - UInt8(ascii: "a"))
            case UInt8(ascii: "0")...UInt8(ascii: "9"): return mask | 1 << UInt64(26 + byte - UInt8(ascii: "0"))
            default: return mask
            }
        }
    }

    /// The number of typos between two words, or nil if there are more than `limit`. Most words
    /// differ in too many letters, so a quick count rules them out before the full comparison.
    private static func typos(between lhs: [Character], and rhs: [Character], limit: Int) -> Int? {
        var unmatched = rhs
        var missing = 0
        for letter in lhs {
            if let index = unmatched.firstIndex(of: letter) {
                unmatched.remove(at: index)
            } else {
                missing += 1
                if missing > limit { return nil }
            }
        }
        guard unmatched.count <= limit else { return nil }
        let distance = editDistance(lhs, rhs)
        return distance <= limit ? distance : nil
    }

    /// The number of single-letter insertions, deletions, substitutions or swaps of
    /// two neighboring letters needed to turn one string into the other
    /// (the "optimal string alignment" version of Levenshtein distance).
    static func editDistance(_ lhs: String, _ rhs: String) -> Int {
        editDistance(Array(lhs), Array(rhs))
    }

    private static func editDistance(_ a: [Character], _ b: [Character]) -> Int {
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
