import XCTest
import AppKit
@testable import Search

@MainActor
final class LunaStandardCursorTests: XCTestCase {
    func testFourStandardCursorsHaveSmallNativeImagesAndValidHotspots() {
        for mode in AgentPointerMode.allCases {
            let cursor = LunaStandardCursor.cursor(mode)
            XCTAssertEqual(cursor.image.size.width, 24)
            XCTAssertEqual(cursor.image.size.height, 24)
            XCTAssertGreaterThanOrEqual(cursor.hotSpot.x, 0)
            XCTAssertLessThan(cursor.hotSpot.x, 24)
            XCTAssertGreaterThanOrEqual(cursor.hotSpot.y, 0)
            XCTAssertLessThan(cursor.hotSpot.y, 24)
            XCTAssertTrue(cursor === LunaStandardCursor.cursor(mode))
        }
    }
}
