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
    }
}
