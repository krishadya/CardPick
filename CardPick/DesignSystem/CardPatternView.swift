//
//  CardPatternView.swift
//  CardPick
//
//  Draws the decorative pattern on a card with SwiftUI's Canvas.
//  Each pattern gives a card family its own recognizable identity.
//

import SwiftUI

struct CardPatternView: View {
    let pattern: CardArtStyle.Pattern
    let color: Color

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let hairline = max(0.6, w / 380)

            switch pattern {
            case .none:
                break

            case .diagonalBands:
                // Wide translucent stripes sweeping across the card.
                for index in 0..<4 {
                    let x = w * (0.3 + 0.2 * CGFloat(index))
                    var band = Path()
                    band.move(to: CGPoint(x: x, y: 0))
                    band.addLine(to: CGPoint(x: x + w * 0.11, y: 0))
                    band.addLine(to: CGPoint(x: x - w * 0.16, y: h))
                    band.addLine(to: CGPoint(x: x - w * 0.27, y: h))
                    band.closeSubpath()
                    context.fill(band, with: .color(color.opacity(index.isMultiple(of: 2) ? 0.6 : 0.35)))
                }

            case .pinstripes:
                // Fine horizontal lines.
                var y: CGFloat = 0
                while y < h {
                    var line = Path()
                    line.move(to: CGPoint(x: 0, y: y))
                    line.addLine(to: CGPoint(x: w, y: y))
                    context.stroke(line, with: .color(color), lineWidth: hairline * 0.8)
                    y += max(3, h * 0.035)
                }

            case .concentricCircles:
                // Rings radiating from the bottom-right corner.
                let center = CGPoint(x: w * 0.95, y: h * 1.05)
                for index in 1...10 {
                    let radius = w * 0.1 * CGFloat(index)
                    let rect = CGRect(x: center.x - radius, y: center.y - radius,
                                      width: radius * 2, height: radius * 2)
                    context.stroke(Path(ellipseIn: rect), with: .color(color), lineWidth: hairline * 1.2)
                }

            case .waves:
                // Flowing sine lines across the lower half.
                for index in 0..<9 {
                    let baseY = h * (0.3 + 0.075 * CGFloat(index))
                    var wave = Path()
                    wave.move(to: CGPoint(x: 0, y: baseY))
                    for x in stride(from: CGFloat(0), through: w, by: max(2, w / 60)) {
                        let phase = (x / w) * 2 * .pi * 1.1 + CGFloat(index) * 0.35
                        wave.addLine(to: CGPoint(x: x, y: baseY + sin(phase) * h * 0.07))
                    }
                    context.stroke(wave, with: .color(color), lineWidth: hairline)
                }

            case .dots:
                // A dot grid that fades out toward the left.
                let step = max(5, w * 0.045)
                for x in stride(from: step / 2, to: w, by: step) {
                    for y in stride(from: step / 2, to: h, by: step) {
                        let fade = Double(x / w)
                        let dot = CGRect(x: x - w * 0.006, y: y - w * 0.006, width: w * 0.012, height: w * 0.012)
                        context.fill(Path(ellipseIn: dot), with: .color(color.opacity(fade)))
                    }
                }

            case .facets:
                // Gem-like triangles on the right side.
                let triangles: [[CGPoint]] = [
                    [CGPoint(x: 0.55, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 0.8, y: 0.45)],
                    [CGPoint(x: 0.55, y: 0), CGPoint(x: 0.8, y: 0.45), CGPoint(x: 0.4, y: 0.55)],
                    [CGPoint(x: 0.8, y: 0.45), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 0.7)],
                    [CGPoint(x: 0.4, y: 0.55), CGPoint(x: 0.8, y: 0.45), CGPoint(x: 0.62, y: 1)],
                    [CGPoint(x: 0.8, y: 0.45), CGPoint(x: 1, y: 0.7), CGPoint(x: 0.62, y: 1)],
                    [CGPoint(x: 1, y: 0.7), CGPoint(x: 1, y: 1), CGPoint(x: 0.62, y: 1)],
                ]
                for (index, triangle) in triangles.enumerated() {
                    var path = Path()
                    path.addLines(triangle.map { CGPoint(x: $0.x * w, y: $0.y * h) })
                    path.closeSubpath()
                    context.fill(path, with: .color(color.opacity(index.isMultiple(of: 2) ? 0.55 : 0.25)))
                }

            case .brushed:
                // Many thin lines with varying strength, like brushed metal.
                var y: CGFloat = 0
                var index = 0
                while y < h {
                    var line = Path()
                    line.move(to: CGPoint(x: 0, y: y))
                    line.addLine(to: CGPoint(x: w, y: y))
                    let strength = 0.25 + 0.75 * abs(sin(Double(index) * 1.7))
                    context.stroke(line, with: .color(color.opacity(strength)), lineWidth: hairline * 0.6)
                    y += max(1.5, h * 0.012)
                    index += 1
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
