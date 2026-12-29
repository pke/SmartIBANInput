import AppKit
import SwiftUI
import Testing
import SmartIBANInput
@testable import SmartIBANDemo

@MainActor
struct DemoColorTests {
    enum Tone { case green, red, neutral }

    @Test func returningToSystemResolvesTheCurrentAppearance() throws {
        let dark = try #require(NSAppearance(named: .darkAqua))
        let light = try #require(NSAppearance(named: .aqua))
        let choices: [DemoTheme] = [.light, .system, .dark, .system]
        let resolved = zip(choices, [dark, dark, light, light]).map { $0.scheme(for: $1) }
        #expect(resolved == [.light, .dark, .dark, .light])
    }

    @Test func validationColors() throws {
        _ = NSApplication.shared
        for dark in [false, true] {
            for (input, expected) in [("GB82WEST12345698765432", Tone.green),
                                      ("DE89370400440532013001", .red), ("DE89", .neutral), ("", .neutral)] {
                var field = IBANFieldState()
                let accepted = field.replace(with: input)
                try #require(accepted)
                let view = NSHostingView(rootView: DemoView(field: field).environment(\.colorScheme, dark ? .dark : .light))
                let window = NSWindow(contentRect: NSRect(origin: .zero, size: view.fittingSize),
                                      styleMask: .borderless, backing: .buffered, defer: false)
                window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                window.contentView = view
                view.layoutSubtreeIfNeeded()
                let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
                view.cacheDisplay(in: view.bounds, to: bitmap)
                // Sample the free space between the text and the trailing controls.
                for (name, y) in [("input", 150), ("result", 285)] {
                    let x = Int(0.78 * CGFloat(bitmap.pixelsWide))
                    let row = Int(CGFloat(y) * CGFloat(bitmap.pixelsHigh) / view.bounds.height)
                    let color = try #require(bitmap.colorAt(x: x, y: row)?.usingColorSpace(.sRGB))
                    let delta = color.greenComponent - color.redComponent
                    let actual: Tone = delta > 0.065 ? .green : delta < -0.065 ? .red : .neutral
                    #expect(actual == expected, "\(name), dark=\(dark), \(input), \(color)")
                }
                window.orderOut(nil)
            }
        }
    }
}
