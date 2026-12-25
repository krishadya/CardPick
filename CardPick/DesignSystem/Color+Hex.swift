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
        self.init(RGB(hex: hex) ?? RGB(red: 0, green: 0, blue: 0))
    }

    init(_ rgb: RGB) {
        self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
    }
}

/// The red, green and blue parts of a color, each from 0 to 1.
/// Used where a color has to be measured or adjusted, not only shown.
struct RGB: Equatable {
    var red: Double
    var green: Double
    var blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Returns nil when the text isn't a six-digit hex color.
    init?(hex: String) {
        let cleaned = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var value: UInt64 = 0
        guard cleaned.count == 6, Scanner(string: cleaned).scanHexInt64(&value) else { return nil }
        red = Double((value >> 16) & 0xFF) / 255
        green = Double((value >> 8) & 0xFF) / 255
        blue = Double(value & 0xFF) / 255
    }

    /// The strongest of the three parts, which is how bright the color looks.
    var brightness: Double { max(red, green, blue) }

    /// 0 for grays; higher for vivid colors.
    var vividness: Double { brightness - min(red, green, blue) }

    /// The same hue, made bright enough to read as light on a dark background.
    func brightened(to target: Double) -> RGB {
        guard brightness > 0, brightness < target else { return self }
        let factor = target / brightness
        return RGB(red: red * factor, green: green * factor, blue: blue * factor)
    }
}
