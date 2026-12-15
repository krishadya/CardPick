// make_app_icon.swift
// Draws the CardPick app icon (three overlapping, slightly rotated card outlines
// in lime green on a dark forest-to-charcoal background) and saves the PNGs used
// by CardPick/Assets.xcassets/AppIcon.appiconset.
//
// Run from the repository root:
//   swift scripts/make_app_icon.swift
//
// Uses only Apple's CoreGraphics and ImageIO, so no dependencies are needed.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let outputFolder = "CardPick/Assets.xcassets/AppIcon.appiconset"

func color(_ hex: String, alpha: CGFloat = 1) -> CGColor {
    let value = UInt32(hex.dropFirst(), radix: 16)!
    return CGColor(srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
                   green: CGFloat((value >> 8) & 0xFF) / 255,
                   blue: CGFloat(value & 0xFF) / 255,
                   alpha: alpha)
}

enum Variant {
    case standard   // light and dark appearance
    case tinted     // grayscale, which iOS tints with the user's chosen color
}

func drawIcon(_ variant: Variant) -> CGImage {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                            space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    let canvas = CGRect(x: 0, y: 0, width: size, height: size)

    // Background (the system applies the rounded mask itself).
    switch variant {
    case .standard:
        let gradient = CGGradient(colorsSpace: space,
                                  colors: [color("#163B30"), color("#101C17"), color("#141917")] as CFArray,
                                  locations: [0, 0.55, 1])!
        context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: CGFloat(size)),
                                   end: CGPoint(x: CGFloat(size), y: 0), options: [])
    case .tinted:
        context.setFillColor(color("#000000"))
        context.fill(canvas)
    }

    // Three card outlines with the real card ratio, back to front.
    let cardWidth: CGFloat = 600
    let cardHeight = cardWidth / 1.586
    let lineWidth: CGFloat = 38
    // Solid colors (not transparency) so overlapping lines don't show seams.
    let cards: [(angle: CGFloat, dx: CGFloat, dy: CGFloat, lime: String, gray: String)] = [
        (16, -46, 54, "#5D8348", "#737373"),
        (4, 0, 0, "#8ABB5F", "#B8B8B8"),
        (-8, 46, -54, "#B9F477", "#FFFFFF"),
    ]
    for card in cards {
        context.saveGState()
        context.translateBy(x: CGFloat(size) / 2 + card.dx, y: CGFloat(size) / 2 + card.dy)
        context.rotate(by: card.angle * .pi / 180)
        let rect = CGRect(x: -cardWidth / 2, y: -cardHeight / 2, width: cardWidth, height: cardHeight)
            .insetBy(dx: lineWidth / 2, dy: lineWidth / 2)
        let path = CGPath(roundedRect: rect, cornerWidth: 58, cornerHeight: 58, transform: nil)

        // Fill each card with the background color so the front card hides the lines behind it.
        context.addPath(path)
        context.setFillColor(variant == .standard ? color("#122721") : color("#000000"))
        context.fillPath()

        context.addPath(path)
        context.setLineWidth(lineWidth)
        let stroke = variant == .standard ? color(card.lime) : color(card.gray)
        context.setStrokeColor(stroke)
        context.strokePath()
        context.restoreGState()
    }
    return context.makeImage()!
}

func save(_ image: CGImage, as name: String) {
    let url = URL(fileURLWithPath: "\(outputFolder)/\(name)")
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("Could not write \(name)") }
    print("Saved \(url.path)")
}

save(drawIcon(.standard), as: "AppIcon.png")
save(drawIcon(.standard), as: "AppIcon-Dark.png")
save(drawIcon(.tinted), as: "AppIcon-Tinted.png")
