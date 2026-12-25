//
//  SearchWidget.swift
//  CardPickWidgets
//
//  A search bar for the Home Screen. iOS doesn't allow typing inside a widget,
//  so tapping the bar opens CardPick with the keyboard ready. The medium size
//  also has shortcuts to four categories.
//

import SwiftUI
import WidgetKit

struct SearchWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SearchWidget", provider: SearchProvider()) { _ in
            SearchWidgetView()
        }
        .configurationDisplayName("Search")
        .description("Tap and start typing where you're about to spend.")
        .supportedFamilies([.systemMedium, .systemSmall, .accessoryCircular])
    }
}

/// The search widget always looks the same, so it needs only one entry.
struct SearchProvider: TimelineProvider {
    struct Entry: TimelineEntry {
        let date: Date
    }

    func placeholder(in context: Context) -> Entry { Entry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [Entry(date: .now)], policy: .never))
    }
}

struct SearchWidgetView: View {
    @Environment(\.widgetFamily) private var family
    private let categories: [SpendCategory] = [.dining, .groceries, .gas, .onlineShopping]

    var body: some View {
        content
            // Small and Lock Screen widgets have a single tap target.
            .widgetURL(DeepLink.search.url)
            .containerBackground(for: .widget) {
                LinearGradient(colors: [Theme.forest, Theme.background], startPoint: .top, endPoint: .bottom)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "magnifyingglass")
                    .font(.title2.weight(.semibold))
                    .widgetAccentable()
            }
            .accessibilityLabel("Search CardPick")
        case .systemSmall:
            VStack(alignment: .leading) {
                Text("Which card?")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                searchBar(prompt: "Search")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(spacing: Spacing.m) {
                Link(destination: DeepLink.search.url) {
                    searchBar(prompt: "Where are you shopping?")
                }
                HStack(spacing: Spacing.s) {
                    ForEach(categories) { category in
                        Link(destination: DeepLink.category(category).url) {
                            shortcut(category)
                        }
                    }
                }
            }
        }
    }

    private func searchBar(prompt: String) -> some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
            Text(prompt)
                .font(.callout)
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spacing.m)
        .frame(height: 46)
        .background(Capsule().fill(Theme.surface))
        .overlay(Capsule().strokeBorder(Theme.border))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Search for a store")
        .accessibilityAddTraits(.isButton)
    }

    private func shortcut(_ category: SpendCategory) -> some View {
        VStack(spacing: Spacing.xs) {
            Image(systemName: category.symbolName)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(height: 20)
            Text(category.shortName)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface.opacity(0.7)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Best card for \(category.displayName)")
        .accessibilityAddTraits(.isButton)
    }
}
