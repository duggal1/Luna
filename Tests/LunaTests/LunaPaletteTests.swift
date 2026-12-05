import AppKit
import XCTest
@testable import Search

@MainActor
final class LunaPaletteTests: XCTestCase {
    private func components(_ color: NSColor, _ dark: Bool) throws -> [Double] {
        let appearance = try XCTUnwrap(NSAppearance(named: dark ? .darkAqua : .aqua))
        var result: [Double]?
        appearance.performAsCurrentDrawingAppearance {
            guard let rgb = color.usingColorSpace(.sRGB) else { return }
            result = [Double(rgb.redComponent), Double(rgb.greenComponent), Double(rgb.blueComponent)]
        }
        return try XCTUnwrap(result)
    }

    private func contrast(_ a: [Double], _ b: [Double]) -> Double {
        func luminance(_ c: [Double]) -> Double {
            let linear = c.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
        }
        let x = luminance(a), y = luminance(b)
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    func testExactCanvasAndAccent() throws {
        for dark in [false, true] {
            let canvas = try components(Palette.NS.ground, dark)
            let expected = dark ? [10.0, 10, 10] : [245.0, 248, 247]
            for (channel, value) in zip(canvas, expected) { XCTAssertEqual(channel, value / 255, accuracy: 0.005) }
            let accent = try components(Palette.NS.agentActivity, dark)
            let blue = dark ? [96.0, 165, 250] : [37.0, 99, 235]
            for (actual, value) in zip(accent, blue) {
                XCTAssertEqual(actual, value / 255, accuracy: 0.005)
            }
        }
    }

    func testDarkSurfaceLadder() throws {
        let values: [(NSColor, Double)] = [
            (Palette.NS.ground, 10), (Palette.NS.card, 16),
            (Palette.NS.action, 0), (Palette.NS.hover, 5),
            (Palette.NS.nested, 10), (Palette.NS.raised, 16),
            (Palette.NS.nestedHover, 5), (Palette.NS.floatingCeiling, 23)
        ]
        for (color, expected) in values {
            for channel in try components(color, true) {
                XCTAssertEqual(channel, expected / 255, accuracy: 0.005)
            }
        }
    }

    func testTextAndActivityContrastOnChromeSurfaces() throws {
        for dark in [false, true] {
            let ink = try components(Palette.NS.ink, dark)
            let muted = try components(Palette.NS.muted, dark)
            let accent = try components(Palette.NS.agentActivity, dark)
            for surface in [Palette.NS.ground, Palette.NS.frame, Palette.NS.control, Palette.NS.raised, Palette.NS.hover, Palette.NS.wash] {
                let fill = try components(surface, dark)
                XCTAssertGreaterThanOrEqual(contrast(ink, fill), 4.5)
                XCTAssertGreaterThanOrEqual(contrast(muted, fill), 4.5)
                XCTAssertGreaterThanOrEqual(contrast(accent, fill), 3)
            }
        }
    }
}
