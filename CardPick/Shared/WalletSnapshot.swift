//
//  WalletSnapshot.swift
//  CardPick
//
//  A small copy of the wallet (card product ids and settings only) that Siri and
//  the widgets can read. The app updates it whenever the wallet changes.
//  It lives in an App Group, a folder on this device shared by the app and its widgets.
//

import Foundation

struct WalletSnapshot: Codable, Hashable {
    struct Card: Codable, Hashable {
        var cardID: String
        var settings: CardSettings
    }

    var cards: [Card] = []

    static let appGroup = "group.com.krishadya.CardPick"
    private static let key = "walletSnapshot"

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    /// The saved wallet, or an empty one if nothing was saved yet.
    static func load(from defaults: UserDefaults = sharedDefaults) -> WalletSnapshot {
        guard let data = defaults.data(forKey: key),
              let snapshot = try? JSONDecoder().decode(WalletSnapshot.self, from: data) else {
            return WalletSnapshot()
        }
        return snapshot
    }

    func save(to defaults: UserDefaults = sharedDefaults) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
