//
//  Appearance.swift
//  CardPick
//
//  Styles the system tab bar to match the CardPick palette on iOS 17 and 18.
//  (On iOS 26 and later the system draws its own glass tab bar.)
//  Navigation bars use the standard dark appearance, which already fits the palette.
//

import SwiftUI
import UIKit

enum Appearance {
    static func apply() {
        let tabBar = UITabBarAppearance()
        tabBar.configureWithOpaqueBackground()
        tabBar.backgroundColor = UIColor(Theme.tabBar)
        tabBar.shadowColor = UIColor(Theme.border)
        let normal = UIColor(Theme.textSecondary)
        for layout in [tabBar.stackedLayoutAppearance, tabBar.inlineLayoutAppearance, tabBar.compactInlineLayoutAppearance] {
            layout.normal.iconColor = normal
            layout.normal.titleTextAttributes = [.foregroundColor: normal]
        }
        UITabBar.appearance().standardAppearance = tabBar
        UITabBar.appearance().scrollEdgeAppearance = tabBar

        // Segmented controls (In store / Online) stay neutral, so lime keeps pointing at the answer.
        let segmented = UISegmentedControl.appearance()
        segmented.selectedSegmentTintColor = UIColor(Theme.border)
        segmented.backgroundColor = UIColor(Theme.surface)
        segmented.setTitleTextAttributes([.foregroundColor: UIColor(Theme.textPrimary),
                                          .font: UIFont.systemFont(ofSize: 15, weight: .semibold)], for: .selected)
        segmented.setTitleTextAttributes([.foregroundColor: UIColor(Theme.textSecondary),
                                          .font: UIFont.systemFont(ofSize: 15, weight: .medium)], for: .normal)
    }
}
