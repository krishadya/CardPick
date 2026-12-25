//
//  HistoryView.swift
//  CardPick
//
//  The last 25 searches, grouped by day. Tapping one repeats it with the current wallet.
//

import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SearchHistoryEntry.createdAt, order: .reverse) private var entries: [SearchHistoryEntry]
    @State private var isConfirmingClear = false

    /// Entries grouped by calendar day, newest day first.
    private var days: [(day: Date, entries: [SearchHistoryEntry])] {
        let grouped = Dictionary(grouping: entries) { Calendar.current.startOfDay(for: $0.createdAt) }
        return grouped.keys.sorted(by: >).map { ($0, grouped[$0] ?? []) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    EmptyStateView(systemImage: "clock.arrow.circlepath",
                                   title: "No searches yet",
                                   message: "Your recent picks will appear here for one-tap repeat.")
                        .frame(maxHeight: .infinity)
                } else {
                    list
                }
            }
            .readableContentWidth()
            .screenBackground()
            .navigationTitle("History")
            .adaptiveTitleDisplayMode()
            .toolbar {
                if !entries.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Clear") { isConfirmingClear = true }
                    }
                }
            }
            .confirmationDialog("Clear all search history?", isPresented: $isConfirmingClear, titleVisibility: .visible) {
                Button("Clear history", role: .destructive) { clearAll() }
            } message: {
                Text("Your wallet is not affected.")
            }
            .navigationDestination(for: PickQuery.self) { query in
                ResultsView(query: query)
            }
            .navigationDestination(for: CardRoute.self) { route in
                CardDetailView(cardID: route.cardID)
            }
        }
    }

    private var list: some View {
        List {
            ForEach(days, id: \.day) { day in
                Section {
                    ForEach(day.entries) { entry in
                        NavigationLink(value: PickQuery.repeating(entry)) {
                            HistoryRow(entry: entry, showsBackground: false)
                        }
                        .listRowBackground(Theme.surface)
                    }
                    .onDelete { offsets in delete(offsets, from: day.entries) }
                } header: {
                    Text(Self.title(for: day.day))
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            Text("CardPick keeps your last \(SearchHistoryEntry.limit) searches. Repeating a search uses your current wallet.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .listRowBackground(Color.clear)
        }
        .scrollContentBackground(.hidden)
    }

    private static func title(for day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
    }

    private func delete(_ offsets: IndexSet, from dayEntries: [SearchHistoryEntry]) {
        for index in offsets {
            modelContext.delete(dayEntries[index])
        }
        HistoryStore.save(modelContext)
    }

    private func clearAll() {
        for entry in entries {
            modelContext.delete(entry)
        }
        withAnimation(Motion.gentle) { HistoryStore.save(modelContext) }
    }
}

/// One past search: what was searched, its details and the card that won.
struct HistoryRow: View {
    let entry: SearchHistoryEntry
    var showsBackground = true
    @Environment(CatalogStore.self) private var catalog

    private var details: String {
        var parts: [String] = []
        if entry.merchantID != nil || entry.customMerchantName != nil {
            parts.append(entry.category.displayName)
        } else {
            parts.append("Category")
        }
        parts.append(entry.channel.displayName)
        if let amount = entry.amount {
            parts.append(RewardFormat.currency(amount))
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(details)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                if let cardID = entry.bestCardID, let card = catalog.card(id: cardID) {
                    Text("Best: \(card.name)")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
            }
            Spacer()
            if showsBackground {
                Image(systemName: "arrow.clockwise")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(showsBackground ? Spacing.m : 0)
        .background {
            if showsBackground {
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface)
            }
        }
        .overlay {
            if showsBackground {
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.border, lineWidth: 1)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Repeats this search with your current cards")
    }
}
