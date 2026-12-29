import XCTest

@MainActor final class DemoTests: XCTestCase {
    func testBritishIBAN() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let field = app.textFields["iban"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        let copy = app.buttons["IBAN kopieren"]
        XCTAssertFalse(copy.isEnabled)
        app.buttons["Fehler"].tap()
        XCTAssertFalse(copy.isEnabled)
        app.buttons["GB"].tap()
        XCTAssertTrue(copy.isEnabled)
        let expected = "GB82 WEST 1234 5698 7654 32"
        XCTAssertEqual(field.value as? String, expected)
        func tap(_ x: CGFloat) {
            field.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: x, dy: field.frame.height / 2)).tap()
        }
        tap(155)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Ziffern")).firstMatch.waitForExistence(timeout: 3))
        tap(79)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Buchstaben")).firstMatch.waitForExistence(timeout: 3))
        field.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertEqual(field.value as? String, "GB82 WST1 2345 6987 6543 2")
        XCTAssertFalse(copy.isEnabled)
        field.typeText("e")
        XCTAssertEqual(field.value as? String, expected)
        XCTAssertTrue(copy.isEnabled)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "UK correction"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
