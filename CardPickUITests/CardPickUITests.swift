//
//  CardPickUITests.swift
//  CardPickUITests
//
//  UI tests use XCTest so the project also works with Xcode 16.
//

import XCTest

final class CardPickUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testAppLaunches() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
    }
}
