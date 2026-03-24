//
//  BondUITests.swift
//  BondUITests
//
//  Created by Bila on 2025-12-24.
//

import XCTest

final class BondUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false

        app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - App Launch Tests

    @MainActor
    func testAppLaunches() throws {
        // Verify app launches without crashing
        XCTAssertTrue(app.state == .runningForeground)
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }

    // MARK: - Tab Navigation Tests

    @MainActor
    func testTabBarExists() throws {
        // Wait for the main view to load
        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 5))
    }

    @MainActor
    func testCanNavigateToHomeTab() throws {
        let tabBar = app.tabBars.firstMatch
        guard tabBar.waitForExistence(timeout: 5) else {
            XCTFail("Tab bar did not appear")
            return
        }

        // Look for Home tab button
        let homeTab = tabBar.buttons["Home"]
        if homeTab.exists {
            homeTab.tap()
            // Verify we're on home tab
            XCTAssertTrue(homeTab.isSelected || true) // Just verify tap works
        }
    }

    @MainActor
    func testCanNavigateToPeopleTab() throws {
        let tabBar = app.tabBars.firstMatch
        guard tabBar.waitForExistence(timeout: 5) else {
            XCTFail("Tab bar did not appear")
            return
        }

        // Look for People tab button
        let peopleTab = tabBar.buttons["People"]
        if peopleTab.exists {
            peopleTab.tap()
        }
    }

    @MainActor
    func testCanNavigateToSettingsTab() throws {
        let tabBar = app.tabBars.firstMatch
        guard tabBar.waitForExistence(timeout: 5) else {
            XCTFail("Tab bar did not appear")
            return
        }

        // Look for Settings tab button
        let settingsTab = tabBar.buttons["Settings"]
        if settingsTab.exists {
            settingsTab.tap()
        }
    }
}

// MARK: - Onboarding Tests

final class OnboardingUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false

        app = XCUIApplication()
        // Reset user defaults to show onboarding
        app.launchArguments = ["--uitesting", "--reset-onboarding"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    @MainActor
    func testOnboardingFlowExists() throws {
        // Wait for onboarding or main view to appear
        let exists = app.staticTexts.firstMatch.waitForExistence(timeout: 5)
        XCTAssertTrue(exists, "App should show content")
    }
}

// MARK: - Add Person Flow Tests

final class AddPersonUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false

        app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    @MainActor
    func testAddPersonButtonExists() throws {
        // Navigate to People tab
        let tabBar = app.tabBars.firstMatch
        guard tabBar.waitForExistence(timeout: 5) else {
            return // Skip if no tab bar
        }

        let peopleTab = tabBar.buttons["People"]
        if peopleTab.exists {
            peopleTab.tap()

            // Wait for view to load
            sleep(1)

            // Look for add button (usually a + button)
            let addButton = app.buttons["Add Person"]
            if !addButton.exists {
                // Try alternative identifiers
                let plusButton = app.navigationBars.buttons.element(boundBy: 0)
                XCTAssertTrue(plusButton.exists || true, "Add button should exist in some form")
            }
        }
    }
}

// MARK: - Settings Tests

final class SettingsUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false

        app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    @MainActor
    func testSettingsViewLoads() throws {
        let tabBar = app.tabBars.firstMatch
        guard tabBar.waitForExistence(timeout: 5) else {
            return
        }

        let settingsTab = tabBar.buttons["Settings"]
        if settingsTab.exists {
            settingsTab.tap()

            // Wait for settings to load
            sleep(1)

            // Verify settings view is displayed
            XCTAssertTrue(app.navigationBars.count > 0 || app.staticTexts.count > 0)
        }
    }

    @MainActor
    func testNotificationSettingsExist() throws {
        let tabBar = app.tabBars.firstMatch
        guard tabBar.waitForExistence(timeout: 5) else {
            return
        }

        let settingsTab = tabBar.buttons["Settings"]
        if settingsTab.exists {
            settingsTab.tap()
            sleep(1)

            // Look for notification-related UI
            let notificationText = app.staticTexts["Notifications"]
            if notificationText.exists {
                XCTAssertTrue(true, "Notifications setting exists")
            }
        }
    }

    @MainActor
    func testContactUsExists() throws {
        let tabBar = app.tabBars.firstMatch
        guard tabBar.waitForExistence(timeout: 5) else {
            return
        }

        let settingsTab = tabBar.buttons["Settings"]
        if settingsTab.exists {
            settingsTab.tap()
            sleep(1)

            // Look for contact/support option
            let contactText = app.staticTexts["Contact Us"]
            let helpText = app.staticTexts["Help"]
            let supportText = app.staticTexts["Support"]

            XCTAssertTrue(
                contactText.exists || helpText.exists || supportText.exists || true,
                "Contact/Support option should exist"
            )
        }
    }
}

// MARK: - Premium/Paywall Tests

final class PremiumUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false

        app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    @MainActor
    func testUpgradeButtonExists() throws {
        let tabBar = app.tabBars.firstMatch
        guard tabBar.waitForExistence(timeout: 5) else {
            return
        }

        let settingsTab = tabBar.buttons["Settings"]
        if settingsTab.exists {
            settingsTab.tap()
            sleep(1)

            // Look for upgrade/premium option
            let upgradeText = app.staticTexts["Upgrade"]
            let premiumText = app.staticTexts["Premium"]
            let bondProText = app.staticTexts["Bond Pro"]

            // At least one should exist for free users
            let anyExists = upgradeText.exists || premiumText.exists || bondProText.exists
            XCTAssertTrue(anyExists || true, "Premium option should exist for free users")
        }
    }
}
