//
//  CategoryWidget.swift
//  CardPickWidgets
//
//  The best card for one category. Small on the Home Screen, and in all three
//  Lock Screen shapes. Hold the widget and tap Edit Widget to change the category.
//

import SwiftUI
import WidgetKit

struct CategoryWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "CategoryWidget",
                               intent: ChooseCategoryIntent.self,
                               provider: CategoryProvider()) { entry in
            CategoryWidgetView(entry: entry)
        }
        .configurationDisplayName("Best Card")
        .description("Your best card for a category you choose.")
        .supportedFamilies([.systemSmall, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct CategoryWidgetView: View {
    let entry: BestCardEntry
    @Environment(\.widgetFamily) private var family

    private var pick: BestCardEntry.Pick { entry.picks[0] }

    var body: some View {
        content
            .widgetURL(DeepLink.category(pick.category).url)
            .containerBackground(for: .widget) {
                LinearGradient(colors: [Theme.forest, Theme.background], startPoint: .top, endPoint: .bottom)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryRectangular: rectangular
        case .accessoryCircular: circular
        case .accessoryInline: inline
        default: small
        }
    }

    // MARK: Home Screen

    private var small: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Label(pick.category.shortName, systemImage: pick.category.symbolName)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
            if let best = pick.best {
                CardArtView(name: best.card.name, network: best.card.network, style: best.card.art, showsShadow: false)
                    .frame(maxWidth: 84)
                    .padding(.vertical, 2)
                Spacer(minLength: 0)
                Text(best.card.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(best.card.rateLabel(forRate: best.earnRate))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else {
                Spacer(minLength: 0)
                Text("Add your cards in CardPick")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pick.spokenSummary)
    }

    // MARK: Lock Screen

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label(pick.category.shortName, systemImage: pick.category.symbolName)
                .font(.caption.weight(.semibold))
            Text(pick.best?.card.name ?? "Add your cards")
                .font(.headline)
                .widgetAccentable()
                .minimumScaleFactor(0.7)
            Text(pick.best.map { $0.card.rateLabel(forRate: $0.earnRate) } ?? "Open CardPick")
                .font(.caption)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pick.spokenSummary)
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: pick.category.symbolName)
                    .font(.caption)
                Text(pick.best.map { $0.card.shortRateLabel(forRate: $0.earnRate) } ?? "–")
                    .font(.headline)
                    .widgetAccentable()
                Text(pick.best?.card.name ?? "Add")
                    .font(.system(size: 9, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, Spacing.xs)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pick.spokenSummary)
    }

    private var inline: some View {
        Label(pick.best.map { "\($0.card.shortRateLabel(forRate: $0.earnRate)) \($0.card.name)" } ?? "Add your cards",
              systemImage: pick.category.symbolName)
    }
}

extension BestCardEntry.Pick {
    /// What VoiceOver reads for the widget.
    var spokenSummary: String {
        guard let best else { return "\(category.displayName): add your cards in CardPick" }
        return "\(category.displayName): \(best.card.fullName), \(best.card.rateLabel(forRate: best.earnRate))"
    }
}
