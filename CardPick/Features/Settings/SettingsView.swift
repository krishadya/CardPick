//
//  SettingsView.swift
//  CardPick
//
//  How estimates work, data status, privacy, and a way to replay onboarding.
//  The full sources and disclaimer screens are planned for Phase B.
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
                    Text("CardPick ranks the cards you own using each card's reward rules. Points are converted to a cash value so cards can be compared fairly. Chase points are valued at 1¢ each, their cash-back value.")
                    Text("Results are estimates. Actual rewards depend on each issuer's terms and on how the merchant classifies your purchase.")
                }
                .listRowBackground(Theme.surface)

                Section("Card data") {
                    LabeledContent("Status", value: catalog.dataStatus == .prototype ? "Prototype" : "Verified")
                    if !catalog.dataNotice.isEmpty {
                        Text(catalog.dataNotice)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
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
