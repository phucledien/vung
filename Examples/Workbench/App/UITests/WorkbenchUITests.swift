import XCTest

final class WorkbenchUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCheckoutIgnoresLateReplyAfterCancelAndRetry() {
        let app = XCUIApplication()
        app.launch()
        if !app.buttons["checkout-openCart"].waitForExistence(timeout: 3) {
            openExample("checkout", in: app)
        }
        press("checkout-openCart", in: app)
        let next = app.buttons["checkout-forward"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertFalse(next.isEnabled)
        press("checkout-add", in: app)
        press("checkout-forward", in: app)
        press("checkout-forward", in: app)
        press("checkout-submit", in: app)
        press("checkout-cancel", in: app)
        press("checkout-submit", in: app)
        press("checkout-successFirst", in: app)
        XCTAssertTrue(app.buttons["checkout-successSecond"].exists)
        press("checkout-successSecond", in: app)
        XCTAssertTrue(app.staticTexts["Order complete"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testMotionControlsAndDesignSystemInteraction() {
        let app = XCUIApplication()
        app.launch()
        openExample("motion", in: app)
        let motion = app.buttons["motion-toggle"]
        XCTAssertTrue(motion.waitForExistence(timeout: 5))
        XCTAssertEqual(motion.label, "Show panel")
        activate(motion)
        XCTAssertEqual(motion.label, "Hide panel")
        activate(motion)
        XCTAssertEqual(motion.label, "Show panel")

        openExample("components", in: app)
        let save = app.buttons["component-save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(save.frame.height, 44)
        activate(save)
        XCTAssertTrue(app.descendants(matching: .any)["component-save-confirmation"].firstMatch.exists)
        let toggle = app.descendants(matching: .any)["component-editable"].firstMatch
        XCTAssertTrue(toggle.exists)
        activate(toggle)
        XCTAssertFalse(save.isEnabled)
    }

    @MainActor
    private func openExample(_ slug: String, in app: XCUIApplication) {
        let row = app.descendants(matching: .any)["example-\(slug)"].firstMatch
        #if os(iOS)
        if !row.exists, app.navigationBars.buttons["Workbench"].exists {
            app.navigationBars.buttons["Workbench"].tap()
        }
        #endif
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        activate(row)
    }

    @MainActor
    private func press(_ id: String, in app: XCUIApplication) {
        let button = app.buttons[id]
        XCTAssertTrue(button.waitForExistence(timeout: 5), id)
        activate(button)
    }

    @MainActor
    private func activate(_ element: XCUIElement) {
        #if os(macOS)
        element.click()
        #else
        element.tap()
        #endif
    }
}
