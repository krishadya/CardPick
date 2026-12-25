//
//  AppRouter.swift
//  CardPick
//
//  App-wide navigation state (which tab is selected) and shared keys.
//

import Foundation
import Observation

enum AppTab: Hashable {
    case pick
    case wallet
    case explore
    case history
}

/// Lets any screen switch tabs, for example an empty state that opens Explore.
@Observable
final class AppRouter {
    var selectedTab: AppTab = .pick
    /// A search to show on the Pick tab, set when a widget is tapped.
    var pendingQuery: PickQuery?

    /// Opens the results for a search from anywhere in the app.
    func open(_ query: PickQuery) {
        selectedTab = .pick
        pendingQuery = query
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
