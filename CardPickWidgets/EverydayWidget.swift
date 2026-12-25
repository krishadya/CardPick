//
//  EverydayWidget.swift
//  CardPickWidgets
//
//  A medium Home Screen widget with the best card for dining, groceries and gas.
//  Tapping a row opens that category in the app.
//

import SwiftUI
import WidgetKit

struct EverydayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EverydayWidget", provider: EverydayProvider()) { entry in
            EverydayWidgetView(entry: entry)
        }
        .configurationDisplayName("Everyday Cards")
        .description("Your best cards for dining, groceries and gas.")
        .supportedFamilies([.systemMedium])
    }
}

struct EverydayWidgetView: View {
    let entry: BestCardEntry

    var body: some View {
        VStack(spacing: Spacing.s) {
            ForEach(entry.picks) { pick in
                Link(destination: DeepLink.category(pick.category).url) {
                    row(pick)
                }
            }
        }
        .frame(maxHeight: .infinity)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Theme.forest, Theme.background], startPoint: .top, endPoint: .bottom)
        }
    }

    private func row(_ pick: BestCardEntry.Pick) -> some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: pick.category.symbolName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 24)
            if let best = pick.best {
                CardArtView(name: best.card.name, network: best.card.network, style: best.card.art, showsShadow: false)
                    .frame(width: 48)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(pick.category.shortName)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                Text(pick.best?.card.name ?? "Add your cards")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            if let best = pick.best {
                Text(best.card.shortRateLabel(forRate: best.earnRate))
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
            }
        }
        .frame(maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pick.spokenSummary)
        .accessibilityAddTraits(.isButton)
    }
}
