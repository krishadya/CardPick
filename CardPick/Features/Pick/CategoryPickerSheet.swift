//
//  CategoryPickerSheet.swift
//  CardPick
//
//  Lets the user correct the category CardPick assumed for a merchant.
//

import SwiftUI

struct CategoryPickerSheet: View {
    @Binding var selection: SpendCategory
    let merchant: Merchant?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    Text("Card issuers decide a purchase's category from the merchant's code, which can differ from what you expect. Choose what best matches your receipt.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)

                    VStack(spacing: Spacing.s) {
                        ForEach(SpendCategory.allCases) { category in
                            Button {
                                selection = category
                                dismiss()
                            } label: {
                                row(for: category)
                            }
                            .buttonStyle(.pressable)
                            .accessibilityAddTraits(selection == category ? .isSelected : [])
                        }
                    }
                }
                .padding(.horizontal, Spacing.screen)
                .padding(.bottom, Spacing.xl)
            }
            .readableContentWidth()
            .screenBackground()
            .navigationTitle(merchant.map { "Category for \($0.name)" } ?? "Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func row(for category: SpendCategory) -> some View {
        let isSelected = selection == category
        return HStack(spacing: Spacing.m) {
            Image(systemName: category.symbolName)
                .foregroundStyle(Theme.accent)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(category.displayName)
                .foregroundStyle(Theme.textPrimary)
            if merchant?.category == category {
                Text("Typical")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, Spacing.s)
                    .padding(.vertical, 2)
                    .overlay(Capsule().strokeBorder(Theme.border, lineWidth: 1))
            }
            Spacer()
            SelectionIndicator(isSelected: isSelected)
        }
        .padding(.horizontal, Spacing.l)
        .frame(minHeight: 50)
        .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
            .strokeBorder(isSelected ? Theme.accent : Theme.border, lineWidth: isSelected ? 1.5 : 1))
    }
}
