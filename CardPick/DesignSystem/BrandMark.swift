//
//  BrandMark.swift
//  CardPick
//
//  The CardPick logo: three overlapping, slightly rotated card outlines in lime.
//  The app icon uses the same drawing on a dark background.
//

import SwiftUI

struct BrandMark: View {
    var size: CGFloat = 36
    var color: Color = Theme.accent

    var body: some View {
        let cardWidth = size * 0.78
        let cardHeight = cardWidth / CardArtView.aspectRatio
        let lineWidth = max(1.5, size * 0.065)
        ZStack {
            ForEach(Array([-16.0, -4.0, 8.0].enumerated()), id: \.offset) { index, angle in
                RoundedRectangle(cornerRadius: cardWidth * 0.1, style: .continuous)
                    .strokeBorder(color.opacity(index == 2 ? 1 : 0.55 + Double(index) * 0.2), lineWidth: lineWidth)
                    .frame(width: cardWidth, height: cardHeight)
                    .rotationEffect(.degrees(angle))
                    .offset(x: CGFloat(index - 1) * size * 0.06, y: CGFloat(1 - index) * size * 0.07)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The logo with the CardPick name and tagline, shown at the top of the Pick screen.
struct BrandHeader: View {
    var body: some View {
        HStack(spacing: Spacing.m) {
            BrandMark(size: 40)
            VStack(alignment: .leading, spacing: 0) {
                Text("CardPick")
                    .font(.title.weight(.heavy))
                    .foregroundStyle(Theme.textPrimary)
                Text("Right card. Every time.")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        // The brand header is decoration-sized; very large text would push the search field off screen.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("CardPick. Right card. Every time.")
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("brand-header")
    }
}

#Preview {
    VStack(spacing: 40) {
        BrandHeader()
        BrandMark(size: 160)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Theme.background)
}
