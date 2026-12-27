import XCTest

final class QiblaUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testCompassShowsAngleDistanceAndAlignsWithinThreeDegrees() {
        let app = XCUIApplication()
        // New York Qibla bearing is ~58.5°; start misaligned at 10°
        app.launchArguments = ["-UITestMode", "-MockCity", "new-york", "-MockHeading", "10"]
        app.launch()

        let angleLabel = app.staticTexts["qiblaAngleValue"]
        XCTAssertTrue(angleLabel.waitForExistence(timeout: 5))
        XCTAssertTrue(angleLabel.label.contains("58° NE") || angleLabel.label.contains("59° NE"))

        let distanceLabel = app.staticTexts["meccaDistanceValue"]
        XCTAssertTrue(distanceLabel.exists)

        let statusLabel = app.otherElements["alignmentStatusLabel"].exists
            ? app.otherElements["alignmentStatusLabel"]
            : app.staticTexts["alignmentStatusLabel"]
        XCTAssertTrue(statusLabel.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Turn right'")).firstMatch.exists)

        // Snap heading to Qibla -> should lock into "Facing Qibla"
        let snapButton = app.buttons["snapToQiblaButton"]
        XCTAssertTrue(snapButton.waitForExistence(timeout: 3))
        snapButton.tap()

        XCTAssertTrue(app.staticTexts["Facing Qibla"].waitForExistence(timeout: 3))
    }

    func testLocationDeniedOpensCityPickerAndUpdatesQibla() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestMode", "-LocationDenied", "-MockHeading", "120"]
        app.launch()

        let chooseCityButton = app.buttons["chooseCityEmptyStateButton"]
        XCTAssertTrue(chooseCityButton.waitForExistence(timeout: 5))
        chooseCityButton.tap()

        let searchField = app.searchFields.firstMatch
        XCTAssertTrue(searchField.waitForExistence(timeout: 3))
        searchField.tap()
        searchField.typeText("London")

        let londonRow = app.buttons["cityRow_london"]
        XCTAssertTrue(londonRow.waitForExistence(timeout: 3))
        londonRow.tap()

        // London Qibla is 119° SE; heading is 120° -> within ±3° -> Facing Qibla!
        let angleLabel = app.staticTexts["qiblaAngleValue"]
        XCTAssertTrue(angleLabel.waitForExistence(timeout: 5))
        XCTAssertTrue(angleLabel.label.contains("119° SE"))
        XCTAssertTrue(app.staticTexts["Facing Qibla"].waitForExistence(timeout: 3))
    }

    func testPoorHeadingAccuracyShowsFigureEightCalibrationHint() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestMode", "-MockCity", "new-york", "-MockHeading", "20", "-MockAccuracy", "-1"]
        app.launch()

        let banner = app.buttons["calibrationBannerButton"]
        XCTAssertTrue(banner.waitForExistence(timeout: 5))
        banner.tap()

        XCTAssertTrue(app.staticTexts["calibrationSheetTitle"].waitForExistence(timeout: 3))
        app.buttons["calibrationDoneButton"].tap()
    }

    func testPrayerTimesTabDisplaysDailySchedule() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestMode", "-MockCity", "new-york", "-MockHeading", "58"]
        app.launch()

        app.tabBars.buttons["Prayers"].tap()

        for prayer in ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"] {
            XCTAssertTrue(
                app.staticTexts[prayer].waitForExistence(timeout: 3),
                "Missing prayer row: \(prayer)"
            )
        }
    }
}
