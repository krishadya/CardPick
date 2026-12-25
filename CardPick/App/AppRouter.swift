//
//  AppRouter.swift
//  CardPick
//
//  App-wide navigation state (which tab is selected) and shared keys.
//

import Foundation
import Observation

enum AppTab: CaseIterable, Hashable {
    case pick
    case wallet
    case explore
    case history

    /// Where the tab sits in the tab bar, counted from the left.
    var position: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

/// Lets any screen switch tabs, for example an empty state that opens Explore.
@Observable
final class AppRouter {
    var selectedTab: AppTab = .pick {
        didSet { if oldValue != selectedTab { previousTab = oldValue } }
    }
    /// The tab shown before this one, so the new screen can slide in from the right side.
    private(set) var previousTab: AppTab?
    /// Something the Pick tab should do next, set when a widget is tapped.
    var pendingLink: DeepLink?

    func open(_ link: DeepLink) {
        selectedTab = .pick
        pendingLink = link
    }
}

enum AppStorageKeys {
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
}

/// Launch arguments used by UI tests to start from a known state.
enum LaunchArguments {
    /// Use an in-memory database and reset onboarding.
    static let uiTesting = "-uiTesting"
    /// Together with `uiTesting`: start on the main tabs instead of onboarding.
    static let skipOnboarding = "-skipOnboarding"
}
