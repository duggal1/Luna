import XCTest
@testable import Search

final class SidebarTileLayoutTests: XCTestCase {
    func testStableSlotsWhenAddingPins() {
        for count in 1...12 {
            let before = SidebarTileLayout.cells(count: count, room: 210, height: 34, gap: 4, compact: false)
            let after = SidebarTileLayout.cells(count: count + 1, room: 210, height: 34, gap: 4, compact: false)
            XCTAssertEqual(before, Array(after.prefix(count)))
            XCTAssertTrue(before.allSatisfy { $0.maxX <= 210 && $0.height == 34 })
        }
    }
    func testResponsiveColumns() {
        XCTAssertEqual(SidebarTileLayout.columns(room: 210, height: 34, gap: 4, compact: false), 3)
        XCTAssertEqual(SidebarTileLayout.columns(room: 76, height: 34, gap: 4, compact: false), 2)
        XCTAssertEqual(SidebarTileLayout.columns(room: 210, height: 34, gap: 4, compact: true), 1)
        XCTAssertTrue(SidebarTileLayout.cells(count: 0, room: 210, height: 34, gap: 4, compact: false).isEmpty)
    }
}
