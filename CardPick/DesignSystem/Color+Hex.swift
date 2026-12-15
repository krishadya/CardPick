//
//  Color+Hex.swift
//  CardPick
//
//  Lets us write colors as hex strings, which is how the design palette
//  and the card artwork in cards.json are specified.
//

import SwiftUI

extension Color {
    /// Creates a color from a six-digit hex string such as "#B9F477" or "B9F477".
    /// Invalid strings produce black so a typo never crashes the app.
    init(hex: String) {
        let cleaned = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var value: UInt64 = 0
        guard cleaned.count == 6, Scanner(string: cleaned).scanHexInt64(&value) else {
            self.init(.sRGB, red: 0, green: 0, blue: 0, opacity: 1)
            return
        }

        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: 1)
    }
}
