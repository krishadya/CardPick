//
//  OnboardingDemoTests.swift
//  CardPickTests
//
//  The onboarding demo uses the real catalog, so these tests fail if a catalog
//  change ever makes an example confusing (a tie, or the same winner twice).
//

import Foundation
import Testing
@testable import CardPick

@Suite("Onboarding demo")
struct OnboardingDemoTests {
    private let demo = OnboardingDemo(catalog: CatalogStore())

    @Test func everyCardAndStoreIsInTheCatalog() {
        #expect(demo.cards.map(\.id) == OnboardingDemo.cardIDs)
        #expect(demo.examples.map(\.id) == OnboardingDemo.merchantIDs)
    }

    @Test func eachStoreHasADifferentClearWinner() {
        #expect(Set(demo.examples.map(\.best.card.id)).count == demo.examples.count)
        for example in demo.examples {
            let others = example.results.filter { $0.card.id != example.best.card.id }
            #expect(others.count == demo.cards.count - 1)
            #expect(others.allSatisfy { $0.effectivePercent < example.best.effectivePercent },
                    "\(example.merchant.name) is a tie")
        }
    }
}

@Suite("Card light")
struct CardLightTests {
    @Test func hexColorsAreReadCorrectly() {
        #expect(RGB(hex: "#FF0080") == RGB(red: 1, green: 0, blue: 128.0 / 255))
        #expect(RGB(hex: "not a color") == nil)
    }

    @Test func brighteningKeepsTheHue() {
        let bright = RGB(red: 0.1, green: 0.2, blue: 0.4).brightened(to: 0.8)
        #expect(abs(bright.red - 0.2) < 0.0001 && abs(bright.green - 0.4) < 0.0001 && abs(bright.blue - 0.8) < 0.0001)
    }

    @Test func everyCardGivesVisibleLight() {
        for card in CatalogStore().cards {
            #expect(card.art.lightColor.brightness >= 0.7, "\(card.name) is too dark to glow")
        }
    }

    @Test func blackCardsUseTheirAccentColor() throws {
        let costco = try #require(CatalogStore().card(id: "costco-anywhere-visa"))
        #expect(costco.art.lightColor.vividness > 0.5)
    }
}
