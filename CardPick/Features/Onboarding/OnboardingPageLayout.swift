//
//  OnboardingPageLayout.swift
//  CardPick
//
//  The shared layout of the three intro pages: a picture on top and a title with
//  a short text below. Titles sit at the same height on every page.
//

import SwiftUI

struct OnboardingPageLayout<Hero: View>: View {
    let title: String
    var tagline: String?
    let message: String
    @ViewBuilder var hero: Hero

    var body: some View {
        VStack(spacing: Spacing.xl) {
            hero
                .frame(maxHeight: .infinity)

            VStack(spacing: Spacing.s) {
                Text(title)
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let tagline {
                    Text(tagline)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
                Text(message)
                    .font(.body)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Spacing.s)
            .frame(maxWidth: .infinity, minHeight: 142, alignment: .top)
        }
        .padding(.top, Spacing.l)
        .screenMargins()
    }
}
