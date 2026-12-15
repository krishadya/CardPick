//
//  CardSettingsView.swift
//  CardPick
//
//  The settings that change how one of the user's cards earns rewards:
//  a chosen bonus category, activated rotating categories, or a membership.
//  Which controls appear comes from the card's catalog data.
//

import SwiftData
import SwiftUI

struct CardSettingsView: View {
    let card: CardProduct
    @Bindable var owned: OwnedCard
    @Environment(\.modelContext) private var modelContext
    /// Today's date, injectable for previews.
    var today: Date = .now

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            if let choices = card.choices, !choices.isEmpty {
                choicePicker(choices)
            }
            if let rotating = card.rotating, rotating.requiresActivation {
                rotatingToggles(rotating)
            }
            if let membership = card.membership, membership.affectsRewards {
                Toggle(isOn: $owned.hasMembership) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("I have \(membership.name)")
                            .foregroundStyle(Theme.textPrimary)
                        Text(membership.note)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .tint(Theme.accent)
                .accessibilityIdentifier("membership-toggle")
            }
        }
        .sensoryFeedback(.selection, trigger: owned.selectedCategoryRaw)
        .sensoryFeedback(.selection, trigger: owned.activatedPeriodsRaw)
        .sensoryFeedback(.selection, trigger: owned.hasMembership)
        // Save each change immediately instead of waiting for SwiftData's autosave.
        .onChange(of: owned.selectedCategoryRaw) { WalletActions.save(modelContext) }
        .onChange(of: owned.activatedPeriodsRaw) { WalletActions.save(modelContext) }
        .onChange(of: owned.hasMembership) { WalletActions.save(modelContext) }
    }

    private func choicePicker(_ choices: [RewardChoice]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Your 3% category")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Menu {
                Picker("Choice category", selection: choiceBinding) {
                    ForEach(choices) { choice in
                        Text(choice.title).tag(choice.id)
                    }
                }
            } label: {
                HStack {
                    Text(card.choice(id: owned.selectedCategoryRaw)?.title ?? "Choose")
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
                .padding(Spacing.m)
                .background(RoundedRectangle(cornerRadius: Radius.small, style: .continuous).fill(Theme.surfaceRaised))
                .overlay(RoundedRectangle(cornerRadius: Radius.small, style: .continuous).strokeBorder(Theme.border))
            }
            .accessibilityLabel("Choice category")
            .accessibilityValue(card.choice(id: owned.selectedCategoryRaw)?.title ?? "")
            .accessibilityIdentifier("choice-picker")
            Text("Match the category selected in your issuer account. You can change it there once a month.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var choiceBinding: Binding<String> {
        Binding {
            owned.selectedCategoryRaw ?? card.defaultChoiceID ?? ""
        } set: { newValue in
            owned.selectedCategoryRaw = newValue
        }
    }

    @ViewBuilder
    private func rotatingToggles(_ rotating: RotatingProgram) -> some View {
        let periods = [rotating.period(on: today), rotating.nextPeriod(after: today)].compactMap { $0 }
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Activated \(card.shortRateLabel(forRate: rotating.rate)) categories")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            if periods.isEmpty {
                Text(rotating.upcomingNote ?? "The next categories haven't been announced yet.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            ForEach(periods) { period in
                Toggle(isOn: activationBinding(period.id)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(period.title)
                            .foregroundStyle(Theme.textPrimary)
                        Text(period.categoryTitle)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .tint(Theme.accent)
                .accessibilityIdentifier("activate-\(period.id)")
            }
            Text("Turn this on after you activate the quarter with the issuer. CardPick can't activate it for you.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func activationBinding(_ periodID: String) -> Binding<Bool> {
        Binding {
            owned.activatedPeriodIDs.contains(periodID)
        } set: { isOn in
            var ids = owned.activatedPeriodIDs
            if isOn { ids.insert(periodID) } else { ids.remove(periodID) }
            owned.activatedPeriodIDs = ids
        }
    }
}
