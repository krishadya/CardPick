//
//  CardSelectionList.swift
//  CardPick
//
//  A searchable multi-select list of catalog cards.
//  Used during onboarding and when editing the wallet.
//

import SwiftUI

struct CardSelectionList: View {
    let cards: [CardProduct]
    @Binding var selection: Set<String>
    @State private var searchText = ""

    private var filteredCards: [CardProduct] {
        let query = MerchantSearch.normalize(searchText)
        guard !query.isEmpty else { return cards }
        return cards.filter { MerchantSearch.normalize($0.fullName).contains(query) }
    }

    var body: some View {
        VStack(spacing: Spacing.m) {
            SearchField(text: $searchText, prompt: "Search \(cards.count) cards")

            ScrollView {
                LazyVStack(spacing: Spacing.s) {
                    ForEach(filteredCards) { card in
                        let isSelected = selection.contains(card.id)
                        Button {
                            toggle(card.id)
                        } label: {
                            CardRow(card: card, subtitle: card.issuer) {
                                SelectionIndicator(isSelected: isSelected)
                            }
                            .overlay(
                                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                                    .strokeBorder(isSelected ? Theme.accent.opacity(0.6) : Color.clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.pressable)
                        .accessibilityLabel(card.fullName)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("card-option-\(card.id)")
                    }

                    if filteredCards.isEmpty {
                        Text("No cards match \u{201C}\(searchText)\u{201D}.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.top, Spacing.xl)
                    }
                }
                .padding(.bottom, Spacing.l)
            }
            .scrollDismissesKeyboard(.immediately)
            .fadingBottomEdge()
        }
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func toggle(_ id: String) {
        if selection.contains(id) {
            selection.remove(id)
        } else {
            selection.insert(id)
        }
    }
}

/// A rounded search field in the CardPick style.
struct SearchField: View {
    @Binding var text: String
    let prompt: String
    /// False when the field sits inside a surface that already has a background and border.
    var hasSurface = true
    var isFocused: FocusState<Bool>.Binding?
    var onSubmit: () -> Void = {}

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.textSecondary)
                .accessibilityHidden(true)

            textField

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .padding(.trailing, -Spacing.m)
                .transition(.scale(scale: 0.6).combined(with: .opacity))
                .accessibilityLabel("Clear search")
            }
        }
        .animation(Motion.quick, value: text.isEmpty)
        .padding(.horizontal, Spacing.l)
        .frame(minHeight: 50)
        .background {
            if hasSurface {
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .fill(Theme.surface)
                    .strokeBorder(Theme.border, lineWidth: 1)
            }
        }
    }

    @ViewBuilder
    private var textField: some View {
        let field = TextField("", text: $text, prompt: Text(prompt).foregroundStyle(Theme.textSecondary))
            .foregroundStyle(Theme.textPrimary)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .submitLabel(.search)
            .onSubmit(onSubmit)
            // Placeholder text disappears while typing, so VoiceOver needs its own label.
            .accessibilityLabel(prompt)

        if let isFocused {
            field.focused(isFocused)
        } else {
            field
        }
    }
}
