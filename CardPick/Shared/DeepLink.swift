//
//  DeepLink.swift
//  CardPick
//
//  The links widgets use to open a place in the app:
//  "cardpick://category/dining" shows the best card for dining, and
//  "cardpick://search" opens the search field ready for typing.
//

import Foundation

enum DeepLink: Hashable {
    case category(SpendCategory)
    case search

    var url: URL {
        switch self {
        case .category(let category): return URL(string: "cardpick://category/\(category.rawValue)")!
        case .search: return URL(string: "cardpick://search")!
        }
    }

    init?(url: URL) {
        guard url.scheme == "cardpick" else { return nil }
        switch url.host() {
        case "category":
            guard let category = SpendCategory(rawValue: url.lastPathComponent) else { return nil }
            self = .category(category)
        case "search":
            self = .search
        default:
            return nil
        }
    }
}
