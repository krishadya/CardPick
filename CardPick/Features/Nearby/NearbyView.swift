//
//  NearbyView.swift
//  CardPick
//
//  A map and list of stores around the user, each with their best card.
//  Optional: it needs location permission and an internet connection.
//

import MapKit
import SwiftData
import SwiftUI

/// Navigation value that opens the Nearby screen.
struct NearbyRoute: Hashable {}

struct NearbyView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(\.openURL) private var openURL
    @Query(sort: \OwnedCard.addedAt) private var ownedCards: [OwnedCard]
    @State private var model = NearbyModel()
    @State private var hasStarted = false

    private var wallet: [WalletCard] {
        ownedCards.compactMap { owned in
            catalog.card(id: owned.cardID).map { WalletCard(product: $0, settings: owned.settings) }
        }
    }

    var body: some View {
        // Each state fades into the next.
        ZStack { content }
            .animation(.easeInOut(duration: 0.3), value: model.state.name)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .screenBackground()
            .navigationTitle("Nearby")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if case .loaded = model.state {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Refresh", systemImage: "arrow.clockwise") { start() }
                    }
                }
            }
            .onAppear {
                // Coming back from a result shouldn't search again.
                guard !hasStarted else { return }
                hasStarted = true
                start()
            }
    }

    private func start() {
        model.start(merchants: catalog.merchants)
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .needsPermission:
            EmptyStateView(systemImage: "location",
                           title: "See stores around you",
                           message: "CardPick uses your location once to ask Apple Maps what's nearby. It isn't saved or shared with anyone else.",
                           actionTitle: "Use my location",
                           action: model.askForPermission)
        case .denied:
            EmptyStateView(systemImage: "location.slash",
                           title: "Location is off",
                           message: "Allow location for CardPick in Settings to see stores around you. Search works without it.",
                           actionTitle: "Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        case .loading:
            NearbySkeleton()
        case .failed(let message):
            EmptyStateView(systemImage: "wifi.exclamationmark",
                           title: "Couldn't load stores",
                           message: "\(message) You can still search for a store by name.",
                           actionTitle: "Try again",
                           action: start)
        case .loaded(let results) where results.all.isEmpty:
            EmptyStateView(systemImage: "mappin.slash",
                           title: "No stores nearby",
                           message: "Apple Maps doesn't list any stores within half a mile.",
                           actionTitle: "Try again",
                           action: start)
        case .loaded(let results):
            storeList(results)
        }
    }

    private func storeList(_ results: NearbyResults) -> some View {
        let wallet = wallet
        return ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Map {
                    UserAnnotation()
                    ForEach(results.all) { store in
                        Marker(store.name, systemImage: store.category.symbolName, coordinate: store.coordinate)
                            .tint(Theme.forest)
                    }
                }
                .frame(height: 240)
                .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Radius.large, style: .continuous).strokeBorder(Theme.graphiteBorder))
                // The list below has the same stores and is easier to use with VoiceOver.
                .accessibilityHidden(true)

                section("Shops and gas", stores: results.shops, wallet: wallet)
                section("Food and fun", stores: results.outings, wallet: wallet)

                Text("Places come from Apple Maps. Stores CardPick doesn't know use the kind of place to guess the category, which you can change on the next screen.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.horizontal, Spacing.screen)
            .padding(.vertical, Spacing.l)
        }
        .readableContentWidth()
    }

    @ViewBuilder
    private func section(_ title: String, stores: [NearbyStore], wallet: [WalletCard]) -> some View {
        if !stores.isEmpty {
            LazyVStack(alignment: .leading, spacing: Spacing.s) {
                SectionHeader(title: title)
                ForEach(Array(stores.enumerated()), id: \.element.id) { index, store in
                    NavigationLink(value: store.query) {
                        NearbyStoreRow(store: store, best: best(for: store, wallet: wallet))
                    }
                    .buttonStyle(.pressable)
                    .entrance(index + 1)
                }
            }
        }
    }

    private func best(for store: NearbyStore, wallet: [WalletCard]) -> Recommendation? {
        let context = PurchaseContext(merchant: store.merchant, category: store.category, channel: .inStore)
        return RecommendationEngine().recommend(for: context, wallet: wallet).best
    }
}

struct NearbyStoreRow: View {
    let store: NearbyStore
    let best: Recommendation?

    private var distanceText: String {
        // Picks feet or miles (or meters) the way road signs do.
        Measurement(value: store.distance, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }

    var body: some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: store.category.symbolName)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Theme.background))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(store.name)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text("\(store.category.displayName) · \(distanceText)")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                Text(best.map { "Use \($0.card.name)" } ?? "None of your cards are accepted")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(best == nil ? Theme.warning : Theme.accent)
                    .lineLimit(1)
            }
            Spacer(minLength: Spacing.s)
            if let best {
                Text(best.card.shortRateLabel(forRate: best.earnRate))
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .padding(Spacing.m)
        .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).strokeBorder(Theme.graphiteBorder, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// The shape of the map and store list, shown while Apple Maps is searching.
struct NearbySkeleton: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                SkeletonBlock(height: 240, cornerRadius: Radius.large)
                SkeletonBlock(width: 110, height: 12)
                VStack(spacing: Spacing.s) {
                    ForEach(0..<6, id: \.self) { _ in row }
                }
            }
            .shimmer()
            .padding(.horizontal, Spacing.screen)
            .padding(.vertical, Spacing.l)
        }
        .scrollDisabled(true)
        .readableContentWidth()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Finding stores near you")
    }

    private var row: some View {
        HStack(spacing: Spacing.m) {
            SkeletonBlock(width: 40, height: 40, cornerRadius: 20)
            VStack(alignment: .leading, spacing: Spacing.s) {
                SkeletonBlock(width: 150, height: 15)
                SkeletonBlock(width: 110, height: 11)
                SkeletonBlock(width: 130, height: 11)
            }
            Spacer()
            SkeletonBlock(width: 40, height: 18)
        }
        .padding(Spacing.m)
        .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
    }
}
