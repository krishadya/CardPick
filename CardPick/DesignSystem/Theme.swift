//
//  Theme.swift
//  CardPick
//
//  The approved CardPick palette, spacing and corner radii in one place.
//  Views use these names instead of hard-coded values so the design stays consistent.
//

import SwiftUI

enum Theme {
    // Approved palette
    static let background = Color(hex: "#101C17")
    static let surface = Color(hex: "#102D25")
    static let accent = Color(hex: "#B9F477")
    static let textPrimary = Color(hex: "#F5F7F2")
    static let textSecondary = Color(hex: "#81978A")
    static let border = Color(hex: "#354A3C")

    // Supporting colors derived from the palette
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

enum Radius {
    static let small: CGFloat = 10
    static let medium: CGFloat = 14
    static let large: CGFloat = 20
}
