//
//  CardSettings.swift
//  CardPick
//
//  The choices a user makes for one of their cards. Kept apart from the SwiftData
//  models so the engine, Siri and the widgets can use it too.
//

import Foundation

/// User choices that change how a card earns rewards.
struct CardSettings: Codable, Hashable {
    /// For cards where the user picks a bonus category: the chosen `RewardChoice` id.
    /// `nil` means the card's default choice.
    var selectedChoiceID: String?
    /// Rotating-category periods the user has activated, by `RotatingPeriod` id.
    var activatedPeriodIDs: Set<String>
    /// For cards whose rewards depend on a membership such as Amazon Prime.
    var hasMembership: Bool

    static let standard = CardSettings(selectedChoiceID: nil, activatedPeriodIDs: [], hasMembership: true)
}
