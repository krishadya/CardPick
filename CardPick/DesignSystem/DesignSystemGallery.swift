//
//  DesignSystemGallery.swift
//  CardPick
//
//  A developer screen that shows the design system's pieces side by side.
//  Used with Xcode previews to check how components and card art look.
//

import SwiftUI

struct DesignSystemGallery: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                Text("Design system")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.textPrimary)

                SectionHeader(title: "Card art patterns")
                ForEach(CardArtStyle.Pattern.allCases, id: \.self) { pattern in
                    CardArtView(name: pattern.rawValue,
                                network: .visa,
                                style: Self.sampleStyle(pattern: pattern))
                }

                SectionHeader(title: "Thumbnail")
                CardArtView(name: "Thumbnail", network: .visa,
                            style: Self.sampleStyle(pattern: .brushed), showsShadow: false)
                    .frame(width: 64)

                SectionHeader(title: "Buttons and chips", actionTitle: "Action", action: {})
                Button("Primary") {}.buttonStyle(.primary)
                Button("Secondary") {}.buttonStyle(.secondary)
                HStack {
                    ChipLabel(title: "Groceries", systemImage: "cart", isSelected: true)
                    ChipLabel(title: "Online")
                }

                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text("Surface card").font(.headline).foregroundStyle(Theme.textPrimary)
                    Text("Secondary text").foregroundStyle(Theme.textSecondary)
                    WarningLabel(text: "3% up to an annual spending cap")
                }
                .surfaceCard(isHighlighted: true)

                EmptyStateView(systemImage: "creditcard",
                               title: "No cards yet",
                               message: "Add the cards you own to get picks.",
                               actionTitle: "Add cards",
                               action: {})
            }
            .padding(.vertical, Spacing.l)
            .screenMargins()
        }
        .screenBackground()
    }

    static func sampleStyle(pattern: CardArtStyle.Pattern) -> CardArtStyle {
        CardArtStyle(gradient: ["#1B3A6B", "#2F63A8", "#5C93D6"],
                     pattern: pattern,
                     patternColor: "#FFFFFF",
                     patternOpacity: 0.18,
                     foreground: "#FFFFFF",
                     issuerWordmark: "ISSUER",
                     issuerStyle: .wideCaps,
                     nameStyle: .boldSans,
                     namePlacement: .bottom)
    }
}

#Preview {
    DesignSystemGallery()
        .preferredColorScheme(.dark)
}
