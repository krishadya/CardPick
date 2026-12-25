//
//  CardPickUITests.swift
//  CardPickUITests
//
//  End-to-end checks of the main flows. UI tests use XCTest so the project
//  also works with Xcode 16. Every launch uses an in-memory database.
//

import XCTest

final class CardPickUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Helpers

    private func launchApp(skipOnboarding: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        if skipOnboarding {
            app.launchArguments.append("-skipOnboarding")
        }
        app.launch()
        return app
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 5), "Missing element: \(element)", file: file, line: line)
        element.tap()
    }

    /// Tabs sit in a bar at the bottom on iPhone and are plain buttons at the top on iPad.
    private func tabButton(_ name: String, in app: XCUIApplication) -> XCUIElement {
        UIDevice.current.userInterfaceIdiom == .pad ? app.buttons[name].firstMatch : app.tabBars.buttons[name]
    }

    private func goThroughIntro(_ app: XCUIApplication) {
        tap(app.buttons["Get started"])
        tap(app.buttons["Next"])
        tap(app.buttons["Choose my cards"])
    }

    // MARK: - Tests

    func testAppLaunchesToOnboarding() {
        let app = launchApp()
        XCTAssertTrue(app.staticTexts["Right card. Every time."].waitForExistence(timeout: 5))
    }

    func testOnboardingAddsSelectedCardsToWallet() {
        let app = launchApp()
        goThroughIntro(app)

        tap(app.buttons["card-option-amex-blue-cash-everyday"])
        tap(app.buttons["card-option-wells-fargo-active-cash"])
        tap(app.buttons["Continue · 2 selected"])

        XCTAssertTrue(app.staticTexts["You're all set"].waitForExistence(timeout: 5))
        tap(app.buttons["Go to Pick"])

        tap(tabButton("Wallet", in: app))
        XCTAssertTrue(app.staticTexts["2 cards"].waitForExistence(timeout: 5))
    }

    func testSkippingCardSelectionShowsEmptyWallet() {
        let app = launchApp()
        goThroughIntro(app)
        tap(app.buttons["Skip for now"])
        tap(app.buttons["Go to Pick"])

        tap(tabButton("Wallet", in: app))
        XCTAssertTrue(app.staticTexts["Your wallet is empty"].waitForExistence(timeout: 5))
    }

    func testAllTabsAreReachable() {
        let app = launchApp(skipOnboarding: true)
        for tab in ["Wallet", "Explore", "History"] {
            tap(tabButton(tab, in: app))
            XCTAssertTrue(app.navigationBars[tab].waitForExistence(timeout: 5), "\(tab) screen did not appear")
        }
        // Pick shows the CardPick brand header instead of a navigation bar.
        tap(tabButton("Pick", in: app))
        XCTAssertTrue(app.descendants(matching: .any)["brand-header"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["settings-button"].exists)
    }

    func testOnboardingQuickSetupForCardsWithRules() {
        let app = launchApp()
        goThroughIntro(app)
        tap(app.buttons["card-option-amazon-prime-visa"])
        tap(app.buttons["Continue · 1 selected"])

        XCTAssertTrue(app.staticTexts["Quick setup"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.switches["membership-toggle"].exists)
        tap(app.buttons["Continue"])
        XCTAssertTrue(app.staticTexts["You're all set"].waitForExistence(timeout: 5))
    }

    func testWalletLayoutToggle() {
        let app = launchApp(skipOnboarding: true)
        tap(tabButton("Explore", in: app))
        tap(app.buttons["explore-toggle-wells-fargo-active-cash"])
        tap(tabButton("Wallet", in: app))

        let toggle = app.buttons["wallet-layout-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.label, "Show as list")
        tap(toggle)
        XCTAssertEqual(app.buttons["wallet-layout-toggle"].label, "Show as cards")
    }

    func testMoreCategoriesOpensResults() {
        let app = launchApp(skipOnboarding: true)
        addTwoCards(app)
        tap(app.buttons["category-more"])
        tap(app.buttons["more-entertainment"])
        XCTAssertTrue(app.descendants(matching: .any)["best-card"].waitForExistence(timeout: 5))
    }

    func testSettingsShowsSourcesForEveryCard() {
        let app = launchApp(skipOnboarding: true)
        tap(app.buttons["settings-button"])
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        // On small iPhones the link starts below the visible part of the list.
        let sources = app.buttons["sources-link"]
        if !sources.waitForExistence(timeout: 2) { app.swipeUp() }
        tap(sources)
        XCTAssertTrue(app.navigationBars["Sources"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Chase Freedom Unlimited"].exists)
    }

    func testMembershipSettingChangesRecommendation() {
        let app = launchApp(skipOnboarding: true)
        tap(tabButton("Explore", in: app))
        tap(app.buttons["explore-toggle-amazon-prime-visa"])
        tap(tabButton("Pick", in: app))

        searchAndOpen(app, "amazon", merchantID: "amazon")
        let best = app.descendants(matching: .any)["best-card"]
        XCTAssertTrue(best.waitForExistence(timeout: 5))
        XCTAssertTrue(best.label.contains("5%"), "Expected 5% with Prime: \(best.label)")

        // Turn off Prime for the card in Wallet.
        tap(tabButton("Wallet", in: app))
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Prime Visa'")).firstMatch)
        let toggle = app.switches["membership-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.switches.firstMatch.tap()

        tap(tabButton("Pick", in: app))
        XCTAssertTrue(best.waitForExistence(timeout: 5))
        XCTAssertTrue(best.label.contains("3%"), "Expected 3% without Prime: \(best.label)")
    }

    private func searchAndOpen(_ app: XCUIApplication, _ text: String, merchantID: String) {
        tap(app.textFields["merchant-search"])
        app.textFields["merchant-search"].typeText(text)
        tap(app.buttons["merchant-\(merchantID)"])
    }

    func testMisspelledMerchantStillFound() {
        let app = launchApp(skipOnboarding: true)
        addTwoCards(app)
        tap(app.textFields["merchant-search"])
        app.textFields["merchant-search"].typeText("Mickey Ds")
        XCTAssertTrue(app.buttons["merchant-mcdonalds"].waitForExistence(timeout: 5))
    }

    func testAddingCardFromExploreUpdatesWallet() {
        let app = launchApp(skipOnboarding: true)
        tap(tabButton("Explore", in: app))
        tap(app.buttons["explore-toggle-chase-freedom-unlimited"])

        tap(tabButton("Wallet", in: app))
        XCTAssertTrue(app.staticTexts["1 card"].waitForExistence(timeout: 5))
    }

    // MARK: - Pick

    /// Adds two cards from Explore so Pick has something to compare.
    private func addTwoCards(_ app: XCUIApplication) {
        tap(tabButton("Explore", in: app))
        tap(app.buttons["explore-toggle-chase-freedom-unlimited"])
        tap(app.buttons["explore-toggle-wells-fargo-active-cash"])
        tap(tabButton("Pick", in: app))
    }

    func testCategoryTileShowsBestCard() {
        let app = launchApp(skipOnboarding: true)
        addTwoCards(app)

        tap(app.buttons["category-dining"])
        let best = app.descendants(matching: .any)["best-card"]
        XCTAssertTrue(best.waitForExistence(timeout: 5))
        XCTAssertTrue(best.label.contains("Freedom Unlimited"), "Unexpected best card: \(best.label)")

        // The search is saved to History.
        tap(tabButton("History", in: app))
        XCTAssertTrue(app.staticTexts["Dining"].waitForExistence(timeout: 5))
    }

    func testMerchantSearchShowsBestCard() {
        let app = launchApp(skipOnboarding: true)
        addTwoCards(app)

        tap(app.textFields["merchant-search"])
        app.textFields["merchant-search"].typeText("Targ")
        tap(app.buttons["merchant-target"])

        let best = app.descendants(matching: .any)["best-card"]
        XCTAssertTrue(best.waitForExistence(timeout: 5))
        XCTAssertTrue(best.label.contains("Active Cash"), "Unexpected best card: \(best.label)")
    }

    func testPickWithEmptyWalletSuggestsAddingCards() {
        let app = launchApp(skipOnboarding: true)
        XCTAssertTrue(app.staticTexts["Add your cards first"].waitForExistence(timeout: 5))
        tap(app.buttons["Add cards"])
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 5))
    }

    func testNearbyExplainsLocationBeforeAsking() {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .location)
        app.launchArguments = ["-uiTesting", "-skipOnboarding"]
        app.launch()
        addTwoCards(app)
        tap(app.buttons["nearby-button"])
        XCTAssertTrue(app.staticTexts["See stores around you"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Use my location"].exists)
    }
}
