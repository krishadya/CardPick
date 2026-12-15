//
//  SettingsView.swift
//  CardPick
//
//  How estimates work, data sources and verification dates, disclaimers,
//  privacy, and a way to replay onboarding.
//

import SwiftUI

struct SettingsView: View {
    @AppStorage(AppStorageKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = true
    @Environment(CatalogStore.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingReset = false

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("How estimates work") {
                    Text("CardPick ranks the cards you own using each card's ongoing reward rules. Points are converted to their cash value so cards compare fairly: Chase Sapphire Preferred points count as 1¢ each, the cash value in Chase's rewards agreement, even though travel transfers can be worth more.")
                    Text("With an amount, estimates apply spending caps assuming none of the cap has been used yet this period. Welcome bonuses and intro rates are never included. Rotating categories count only after you mark them activated.")
                    Text("\u{201C}Conditional\u{201D} means the bonus depends on something CardPick can't check, such as how the merchant classifies the purchase.")
                }
                .listRowBackground(Theme.surface)

                Section("Card data") {
                    LabeledContent("Status", value: catalog.dataStatus == .prototype ? "Prototype" : "Verified")
                    if let checked = catalog.cards.compactMap(\.verifiedOn).max() {
                        LabeledContent("Last checked", value: CatalogDate.display(checked))
                    }
                    NavigationLink("Sources for each card") {
                        SourcesView()
                    }
                    .accessibilityIdentifier("sources-link")
                    if !catalog.dataNotice.isEmpty {
                        Text(catalog.dataNotice)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .listRowBackground(Theme.surface)

                Section("Merchant categories") {
                    Text(catalog.merchantNotice)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .listRowBackground(Theme.surface)

                Section("Disclaimer") {
                    Text("CardPick gives general estimates, not financial advice. Always check your card's current terms with the issuer.")
                    Text("Card artwork is a stylized design made for CardPick with no issuer logos.")
                }
                .listRowBackground(Theme.surface)

                Section("Privacy") {
                    Text("CardPick stores only which card products you own and your recent searches, on this device. It never asks for card numbers, CVVs or bank logins, and it works offline.")
                }
                .listRowBackground(Theme.surface)

                Section {
                    Button("Show onboarding again") { isConfirmingReset = true }
                        .foregroundStyle(Theme.accent)
                }
                .listRowBackground(Theme.surface)

                Section {
                    LabeledContent("Version", value: appVersion)
                    Text("CardPick is not affiliated with any card issuer or merchant. Card names are trademarks of their owners.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .listRowBackground(Theme.surface)
            }
            .foregroundStyle(Theme.textPrimary)
            .scrollContentBackground(.hidden)
            .readableContentWidth()
            .screenBackground()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .confirmationDialog("Show onboarding again?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
                Button("Show onboarding") {
                    dismiss()
                    hasCompletedOnboarding = false
                }
            } message: {
                Text("Your wallet and history are kept.")
            }
        }
    }
}

/// Every card's official source links and the date they were checked.
struct SourcesView: View {
    @Environment(CatalogStore.self) private var catalog

    var body: some View {
        List {
            ForEach(catalog.cards) { card in
                Section(card.fullName) {
                    ForEach(card.sources, id: \.url) { source in
                        Link(destination: source.url) {
                            HStack {
                                Text(source.title)
                                    .foregroundStyle(Theme.accent)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Theme.accent)
                            }
                        }
                    }
                    Text(card.verifiedOn.map { "Checked on \(CatalogDate.display($0))" } ?? "Not verified")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .listRowBackground(Theme.surface)
            }
        }
        .foregroundStyle(Theme.textPrimary)
        .scrollContentBackground(.hidden)
        .readableContentWidth()
        .screenBackground()
        .navigationTitle("Sources")
        .navigationBarTitleDisplayMode(.inline)
    }
}
