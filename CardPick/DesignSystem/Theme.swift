//
//  Theme.swift
//  CardPick
//
//  The approved CardPick palette, spacing and corner radii in one place.
//  Views use these names instead of hard-coded values so the design stays consistent.
//

import SwiftUI

enum Theme {
    // Core palette
    static let background = Color(hex: "#101C17")
    /// Forest green, used for highlighted surfaces such as the best card.
    static let forest = Color(hex: "#102D25")
    static let accent = Color(hex: "#B9F477")
    static let textPrimary = Color(hex: "#F5F7F2")
    /// Lighter than the original #81978A for better contrast (about 7:1 on the background).
    static let textSecondary = Color(hex: "#9DAFA3")
    static let border = Color(hex: "#354A3C")

    // Graphite surfaces, so not every container is green
    /// Default container color: dark charcoal with a hint of green.
    static let surface = Color(hex: "#1A201E")
    /// Controls and nested elements that sit on a surface.
    static let surfaceRaised = Color(hex: "#232A27")
    static let graphiteBorder = Color(hex: "#2E3833")

    // Supporting colors
    static let surfaceHighlight = Color(hex: "#16392F")
    static let tabBar = Color(hex: "#0D1813")
    static let onAccent = Color(hex: "#101C17")
    static let warning = Color(hex: "#E8B04A")
    static let danger = Color(hex: "#F07167")
}

enum Spacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
    /// Horizontal padding used by every screen.
    static let screen: CGFloat = 20
}

/// Widths that keep layouts comfortable on large screens (iPad, landscape).
enum Layout {
    /// Scrolling content never gets wider than this, so text lines stay readable.
    static let readableWidth: CGFloat = 640
    /// Onboarding pages are a little narrower.
    static let onboardingWidth: CGFloat = 560
}

enum Radius {
    static let small: CGFloat = 10
    static let medium: CGFloat = 14
    static let large: CGFloat = 20
}
