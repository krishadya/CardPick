//
//  BestCardIntents.swift
//  CardPick
//
//  The two questions Siri and Shortcuts can answer: the best card for a store
//  and the best card for a category. Neither needs to open the app.
//

import AppIntents
import SwiftUI

struct BestCardForStoreIntent: AppIntent {
    static let title: LocalizedStringResource = "Best Card for a Store"
    static let description = IntentDescription("Finds which of your cards earns the most at a store.")

    @Parameter(title: "Store", requestValueDialog: "Which store?")
    var store: MerchantEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Find the best card for \(\.$store)")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog & ShowsSnippetView {
        let quickPick = QuickPick()
        guard let merchant = quickPick.catalog.merchant(id: store.id) else {
            throw $store.needsValueError("Which store?")
        }
        let result = quickPick.result(for: merchant)
        let answer = QuickPick.spokenAnswer(for: result, place: "at \(merchant.name)")
        return .result(value: result.best?.card.fullName ?? "",
                       dialog: "\(answer)",
                       view: BestCardSnippet(title: merchant.name, best: result.best))
    }
}

struct BestCardForCategoryIntent: AppIntent {
    static let title: LocalizedStringResource = "Best Card for a Category"
    static let description = IntentDescription("Finds which of your cards earns the most in a spending category.")

    @Parameter(title: "Category", requestValueDialog: "Which category?")
    var category: SpendCategory

    static var parameterSummary: some ParameterSummary {
        Summary("Find the best card for \(\.$category)")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog & ShowsSnippetView {
        let result = QuickPick().result(for: category)
        let answer = QuickPick.spokenAnswer(for: result, place: "for \(category.displayName.lowercased())")
        return .result(value: result.best?.card.fullName ?? "",
                       dialog: "\(answer)",
                       view: BestCardSnippet(title: category.displayName, best: result.best))
    }
}

/// The card shown under Siri's answer.
struct BestCardSnippet: View {
    let title: String
    let best: Recommendation?

    var body: some View {
        if let best {
            HStack(spacing: Spacing.l) {
                CardArtView(name: best.card.name, network: best.card.network, style: best.card.art, showsShadow: false)
                    .frame(width: 96)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                    Text(best.card.fullName)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(best.card.rateLabel(forRate: best.earnRate))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
                Spacer(minLength: 0)
            }
            .padding(Spacing.l)
            .background(Theme.background)
        }
    }
}
