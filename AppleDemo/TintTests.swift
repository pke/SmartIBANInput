import XCTest
import UIKit

@MainActor final class TintTests: XCTestCase {
    private enum Tone { case green, red, neutral }

    private func tone(_ image: UIImage, at point: CGPoint) -> Tone {
        let scale = image.scale
        let rect = CGRect(x: point.x * scale, y: point.y * scale, width: 5, height: 5)
        let patch = image.cgImage!.cropping(to: rect)!
        var rgba = [UInt8](repeating: 0, count: 4)
        rgba.withUnsafeMutableBytes { bytes in
            let context = CGContext(data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8,
                                    bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            context.draw(patch, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        let delta = Int(rgba[1]) - Int(rgba[0])
        return delta > 16 ? .green : delta < -16 ? .red : .neutral
    }

    func testMixedKeys() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let field = app.textFields["iban"]
        field.tap()
        field.typeText("fr")
        XCTAssertTrue(app.keys["1"].waitForExistence(timeout: 4))
        let zero = app.buttons["iban.digit.0"]
        XCTAssertFalse(zero.exists)
        field.typeText("142004101005")
        XCTAssertTrue(zero.waitForExistence(timeout: 4))
        XCTAssertTrue(app.keys["M"].waitForExistence(timeout: 4))
        for digit in "1234567890" {
            XCTAssertTrue(app.buttons["iban.digit." + String(digit)].isHittable)
        }
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Mixed"
        shot.lifetime = .keepAlways
        add(shot)
        var expected = "FR142004101005"
        for character in "0500013M026" {
            let key = String(character)
            if character.isNumber {
                app.buttons["iban.digit." + key].tap()
            } else {
                app.keys[key].tap()
            }
            expected += key
            XCTAssertEqual((field.value as? String)?.replacingOccurrences(of: " ", with: ""), expected)
        }
        XCTAssertTrue(app.keys["1"].waitForExistence(timeout: 4))
        XCTAssertFalse(zero.exists)
        field.typeText("06")
        XCTAssertEqual(field.value as? String, "FR14 2004 1010 0505 0001 3M02 606")
        XCTAssertTrue(app.buttons["IBAN kopieren"].isEnabled)
    }

    func testSuggestions() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let field = app.textFields["iban"]
        field.tap()
        field.typeText("g")
        let gb = app.buttons["iban.country.GB"]
        XCTAssertTrue(gb.waitForExistence(timeout: 4))
        gb.tap()
        XCTAssertEqual(field.value as? String, "GB")
        XCTAssertTrue(app.keys["1"].waitForExistence(timeout: 4))
        field.typeText("82")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Bankkennung")).firstMatch.waitForExistence(timeout: 4))
        XCTAssertTrue(app.keys["W"].waitForExistence(timeout: 4))
    }

    func testValidationColors() {
        let app = XCUIApplication()
        app.launch()
        let field = app.textFields["iban"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        let title = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Ohne Leerzeichen")).firstMatch
        for mode in ["Hell", "Dunkel"] {
            app.buttons["Darstellung"].tap()
            app.buttons[mode].tap()
            func check(_ expected: Tone, _ name: String) {
                let box = field.frame
                let panelY = title.frame.midY
                let shot = XCUIScreen.main.screenshot()
                let attachment = XCTAttachment(screenshot: shot)
                attachment.name = "\(mode)-\(name)"
                attachment.lifetime = .keepAlways
                add(attachment)
                // Sample away from glyphs and the border of each box.
                let x = box.maxX - 18
                XCTAssertEqual(tone(shot.image, at: CGPoint(x: x, y: box.midY)), expected, "Field \(name)")
                XCTAssertEqual(tone(shot.image, at: CGPoint(x: x, y: panelY)), expected, "Panel \(name)")
                XCTAssertEqual(app.buttons["IBAN kopieren"].isEnabled, expected == .green)
            }
            app.buttons["GB"].tap()
            check(.green, "valid")
            app.buttons["Fehler"].tap()
            check(.red, "checksum")
            app.buttons["Leeren"].tap()
            check(.neutral, "empty")
        }
        field.tap()
        field.typeText("de89")
        XCTAssertEqual(field.value as? String, "DE89")
        XCTAssertFalse(app.buttons["IBAN kopieren"].isEnabled)
        XCTAssertEqual(tone(XCUIScreen.main.screenshot().image,
                            at: CGPoint(x: field.frame.maxX - 18, y: field.frame.midY)), .neutral)
    }
}

extension TintTests {
    func testLightToSystemDark() throws {
        // A system-mode test must leave the device preference unchanged.
        try XCTSkipUnless(XCUIDevice.shared.appearance == .dark, "Requires a dark system appearance")
        let app = XCUIApplication()
        app.launch()
        let field = app.textFields["iban"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        let title = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Ohne Leerzeichen")).firstMatch
        for sample in ["Fehler","GB"] {
            app.buttons[sample].tap()
            let value = field.value as? String
            for mode in ["Hell","System"] {
                app.buttons["Darstellung"].tap()
                app.buttons[mode].tap()
                XCTAssertEqual(field.value as? String, value)
                XCTAssertEqual(app.buttons["IBAN kopieren"].isEnabled, sample == "GB")
                let boxes = [field.frame, title.frame, app.staticTexts["IBAN prüfen"].frame]
                let shot = XCUIScreen.main.screenshot()
                let attachment = XCTAttachment(screenshot: shot)
                attachment.name = "\(mode)-\(sample)"
                attachment.lifetime = .keepAlways
                add(attachment)
                for box in boxes {
                    let rect = box.insetBy(dx: 4, dy: 3).applying(.init(scaleX: shot.image.scale, y: shot.image.scale))
                    let patch = try XCTUnwrap(shot.image.cgImage?.cropping(to: rect))
                    let w = patch.width, h = patch.height
                    var pixels = [UInt8](repeating: 0, count: w*h)
                    pixels.withUnsafeMutableBytes { data in
                        let ctx = CGContext(data: data.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                            bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)!
                        ctx.draw(patch, in: CGRect(x: 0, y: 0, width: w, height: h))
                    }
                    let shades = pixels.sorted()
                    let bg = shades[shades.count/2]
                    let ink = shades[mode == "Hell" ? shades.count/100 : shades.count*99/100]
                    print("Theme \(mode) \(sample) \(box) bg \(bg) ink \(ink)")
                    XCTAssertTrue(mode == "Hell" ? bg > 150 && ink < 120 : bg < 120 && ink > 150)
                }
            }
        }
    }
}
