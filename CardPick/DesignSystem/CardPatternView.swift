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
    /// A second color some patterns use for an accent line or edge marks.
    var accent: Color?

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let hairline = max(0.6, w / 380)

            switch pattern {
            case .none:
                break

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

            case .lightStreak:
                // A soft glow band with a bright core, curving up from the left edge.
                for (spread, alpha) in [(0.09, 0.12), (0.05, 0.22), (0.02, 0.5), (0.006, 1.0)] {
                    var streak = Path()
                    streak.move(to: CGPoint(x: -w * 0.05, y: h * 0.82))
                    streak.addQuadCurve(to: CGPoint(x: w * 1.05, y: h * 0.38),
                                        control: CGPoint(x: w * 0.55, y: h * 0.86))
                    context.stroke(streak, with: .color(color.opacity(alpha)), lineWidth: h * spread)
                }
                // Faint secondary sweeps above it.
                for index in 0..<3 {
                    var sweep = Path()
                    let offset = h * (0.12 + 0.1 * CGFloat(index))
                    sweep.move(to: CGPoint(x: -w * 0.05, y: h * 0.7 - offset))
                    sweep.addQuadCurve(to: CGPoint(x: w * 1.05, y: h * 0.25 - offset),
                                       control: CGPoint(x: w * 0.5, y: h * 0.75 - offset))
                    context.stroke(sweep, with: .color(color.opacity(0.12)), lineWidth: h * 0.04)
                }

            case .crossingLines:
                // Three thin lines of light crossing near the middle.
                let lines: [(CGPoint, CGPoint)] = [
                    (CGPoint(x: 0.02, y: 1.0), CGPoint(x: 0.75, y: 0.0)),
                    (CGPoint(x: 0.38, y: 1.0), CGPoint(x: 0.82, y: 0.0)),
                    (CGPoint(x: 0.16, y: 1.0), CGPoint(x: 1.0, y: 0.22)),
                ]
                for (start, end) in lines {
                    var line = Path()
                    line.move(to: CGPoint(x: start.x * w, y: start.y * h))
                    line.addLine(to: CGPoint(x: end.x * w, y: end.y * h))
                    context.stroke(line, with: .color(color.opacity(0.35)), lineWidth: hairline * 4)
                    context.stroke(line, with: .color(color), lineWidth: hairline * 1.3)
                }

            case .sweepingBands:
                // Broad translucent curved bands, like a waving flag.
                for index in 0..<4 {
                    var band = Path()
                    let y = h * (-0.1 + 0.32 * CGFloat(index))
                    band.move(to: CGPoint(x: -w * 0.1, y: y + h * 0.35))
                    band.addQuadCurve(to: CGPoint(x: w * 1.1, y: y - h * 0.05),
                                      control: CGPoint(x: w * 0.45, y: y - h * 0.15))
                    band.addLine(to: CGPoint(x: w * 1.1, y: y + h * 0.1))
                    band.addQuadCurve(to: CGPoint(x: -w * 0.1, y: y + h * 0.5),
                                      control: CGPoint(x: w * 0.45, y: y + h * 0.02))
                    band.closeSubpath()
                    context.fill(band, with: .color(color.opacity(index.isMultiple(of: 2) ? 0.55 : 0.3)))
                }

            case .diagonalSweep:
                // A color wedge from the top right toward the bottom left, plus a thin accent line.
                var wedge = Path()
                wedge.move(to: CGPoint(x: w * 0.42, y: 0))
                wedge.addLine(to: CGPoint(x: w, y: 0))
                wedge.addLine(to: CGPoint(x: w, y: h * 0.42))
                wedge.addLine(to: CGPoint(x: w * 0.28, y: h))
                wedge.addLine(to: CGPoint(x: 0, y: h))
                wedge.addLine(to: CGPoint(x: 0, y: h * 0.88))
                wedge.closeSubpath()
                context.fill(wedge, with: .linearGradient(Gradient(colors: [color, color.opacity(0.15)]),
                                                         startPoint: CGPoint(x: w, y: 0),
                                                         endPoint: CGPoint(x: w * 0.2, y: h)))
                if let accent {
                    var line = Path()
                    line.move(to: CGPoint(x: w * 0.3, y: h))
                    line.addLine(to: CGPoint(x: w, y: h * 0.28))
                    context.stroke(line, with: .color(accent), lineWidth: hairline * 2.2)
                }

            case .waves:
                // Layered waves; each has a thin lit edge so it reads as depth.
                let waves: [(start: CGFloat, lift: CGFloat, end: CGFloat, alpha: Double)] = [
                    (0.72, 0.22, 0.44, 0.45), (0.9, 0.36, 0.66, 0.6),
                ]
                for wave in waves {
                    var edge = Path()
                    edge.move(to: CGPoint(x: -w * 0.05, y: h * wave.start))
                    edge.addQuadCurve(to: CGPoint(x: w * 1.05, y: h * wave.end),
                                      control: CGPoint(x: w * 0.42, y: h * wave.lift))
                    var area = edge
                    area.addLine(to: CGPoint(x: w * 1.05, y: h * 1.05))
                    area.addLine(to: CGPoint(x: -w * 0.05, y: h * 1.05))
                    area.closeSubpath()
                    context.fill(area, with: .linearGradient(Gradient(colors: [color.opacity(wave.alpha), color.opacity(0)]),
                                                             startPoint: CGPoint(x: w * 0.6, y: h * wave.lift),
                                                             endPoint: CGPoint(x: w * 0.4, y: h * 1.1)))
                    context.stroke(edge, with: .color(color.opacity(0.6)), lineWidth: hairline)
                }

            case .orbs:
                for (x, y, radius, alpha) in [(0.84, 0.08, 0.42, 0.5), (1.0, 0.36, 0.42, 0.4), (0.1, 1.15, 0.36, 0.3)] {
                    let r = w * radius
                    let circle = Path(ellipseIn: CGRect(x: w * x - r, y: h * y - r, width: r * 2, height: r * 2))
                    context.fill(circle, with: .linearGradient(Gradient(colors: [color.opacity(alpha), color.opacity(alpha * 0.2)]),
                                                               startPoint: CGPoint(x: w * x, y: h * y - r),
                                                               endPoint: CGPoint(x: w * x, y: h * y + r)))
                }

            case .guilloche:
                // Fine flowing lines that bunch together on the right, like security printing.
                for index in 0..<36 {
                    var line = Path()
                    let t = CGFloat(index) / 35
                    line.move(to: CGPoint(x: w * (0.25 + 0.35 * t), y: -h * 0.05))
                    for step in 0...40 {
                        let y = h * (-0.05 + 1.1 * CGFloat(step) / 40)
                        let wave = sin(Double(step) / 40 * .pi * 2 + Double(t) * 2.4) * Double(w) * 0.12
                        let x = w * (0.25 + 0.35 * t) + CGFloat(wave) * (0.4 + t) + (y / h) * w * 0.25
                        line.addLine(to: CGPoint(x: x, y: y))
                    }
                    context.stroke(line, with: .color(color), lineWidth: hairline * 0.6)
                }
                if let accent {
                    // Three short marks on the right edge.
                    for index in 0..<3 {
                        let rect = CGRect(x: w * 0.965, y: h * (0.08 + 0.085 * CGFloat(index)),
                                          width: w * 0.035, height: h * 0.055)
                        context.fill(Path(rect), with: .color(accent))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
