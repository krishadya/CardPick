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

        tap(app.tabBars.buttons["Wallet"])
        XCTAssertTrue(app.staticTexts["2 cards"].waitForExistence(timeout: 5))
    }

    func testSkippingCardSelectionShowsEmptyWallet() {
        let app = launchApp()
        goThroughIntro(app)
        tap(app.buttons["Skip for now"])
        tap(app.buttons["Go to Pick"])

        tap(app.tabBars.buttons["Wallet"])
        XCTAssertTrue(app.staticTexts["Your wallet is empty"].waitForExistence(timeout: 5))
    }

    func testAllTabsAreReachable() {
        let app = launchApp(skipOnboarding: true)
        for tab in ["Wallet", "Explore", "History", "Pick"] {
            tap(app.tabBars.buttons[tab])
            XCTAssertTrue(app.navigationBars[tab].waitForExistence(timeout: 5), "\(tab) screen did not appear")
        }
    }

    func testAddingCardFromExploreUpdatesWallet() {
        let app = launchApp(skipOnboarding: true)
        tap(app.tabBars.buttons["Explore"])
        tap(app.buttons["explore-toggle-chase-freedom-unlimited"])

        tap(app.tabBars.buttons["Wallet"])
        XCTAssertTrue(app.staticTexts["1 card"].waitForExistence(timeout: 5))
    }
}
