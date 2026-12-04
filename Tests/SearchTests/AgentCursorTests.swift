import AppKit
import WebKit
import XCTest
@testable import Search

@MainActor
final class AgentCursorTests: XCTestCase {
    override class func setUp() {
        TestWorld.enter()
        super.setUp()
    }

    func testHotspotUsesSameZoomAndAxisAsInput() throws {
        let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 500, height: 400))
        web.pageZoom = 1.25
        let at = try XCTUnwrap(PageHands.localPoint(web, at: [80, 100]))
        XCTAssertEqual(at.x, 100, accuracy: 0.001)
        XCTAssertEqual(at.y, web.isFlipped ? 125 : 275, accuracy: 0.001)
        XCTAssertNil(PageHands.localPoint(web, at: [Double.nan, 0]))
        XCTAssertNil(PageHands.localPoint(web, at: [0]))
    }

    func testUnhostedStageDoesNotShowPointer() {
        let stage = StageView(frame: NSRect(x: 0, y: 0, width: 500, height: 400))
        let web = WKWebView(frame: stage.bounds)
        stage.show(web)
        XCTAssertFalse(stage.presentAgentCursor(on: web, at: NSPoint(x: 50, y: 50), mode: .arrow, clicked: true))
        XCTAssertFalse(stage.subviews.contains { $0 is AgentCursorOverlay })
        let overlay = AgentCursorOverlay(web: web)
        XCTAssertNil(overlay.hitTest(NSPoint(x: 50, y: 50)))
    }

    func testAllFinrowModesRenderInBothAppearances() throws {
        _ = NSApplication.shared
        for dark in [false, true] {
            for mode in AgentPointerMode.allCases {
                let glyph = AgentCursorGlyph(frame: NSRect(x: 0, y: 0, width: 64, height: 64))
                glyph.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                glyph.mode = mode
                let bitmap = try XCTUnwrap(glyph.bitmapImageRepForCachingDisplay(in: glyph.bounds))
                glyph.cacheDisplay(in: glyph.bounds, to: bitmap)
                var blue = 0
                for y in 0..<bitmap.pixelsHigh {
                    for x in 0..<bitmap.pixelsWide {
                        guard let c = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                        if c.alphaComponent > 0.8 && c.blueComponent > c.redComponent + 0.25 && c.blueComponent > c.greenComponent + 0.1 { blue += 1 }
                    }
                }
                XCTAssertGreaterThan(blue, 30, "\(mode.rawValue) \(dark): rendered blue edge and globe")
                if let dir = ProcessInfo.processInfo.environment["SEARCH_RENDER_DIR"] {
                    try bitmap.representation(using: .png, properties: [:])?.write(to:
                        URL(fileURLWithPath: dir).appendingPathComponent("\(mode.rawValue)-\(dark ? "dark" : "light").png"))
                }
            }
        }
    }
}
