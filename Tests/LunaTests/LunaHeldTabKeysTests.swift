import XCTest
import AppKit
@testable import Search

@MainActor
final class LunaHeldTabKeysTests: XCTestCase {
    override class func setUp() {
        TestWorld.enter()
        super.setUp()
    }

    func testRepeatRateAndWindowIsolation() {
        let a = NSObject(), b = NSObject()
        let owner = ObjectIdentifier(a), other = ObjectIdentifier(b)
        var gate = LunaHeldTabKeys()
        XCTAssertFalse(gate.accept(action: .close, owner: owner, keyCode: 13, repeated: true, now: 1))
        XCTAssertTrue(gate.accept(action: .close, owner: owner, keyCode: 13, repeated: false, now: 1))
        XCTAssertFalse(gate.accept(action: .close, owner: owner, keyCode: 13, repeated: true, now: 1.03))
        XCTAssertTrue(gate.accept(action: .close, owner: owner, keyCode: 13, repeated: true, now: 1.15))
        XCTAssertFalse(gate.accept(action: .close, owner: other, keyCode: 13, repeated: true, now: 2))
        XCTAssertFalse(gate.accept(action: .new, owner: owner, keyCode: 17, repeated: true, now: 2))
        XCTAssertTrue(gate.accept(action: .new, owner: other, keyCode: 17, repeated: false, now: 2))
        XCTAssertFalse(gate.accept(action: .new, owner: other, keyCode: 17, repeated: true, now: 2.05))
        XCTAssertTrue(gate.accept(action: .new, owner: other, keyCode: 17, repeated: true, now: 2.2))
    }

    func testReleaseInvalidatesRepeatAndOtherKeysDoNot() {
        let object = NSObject()
        let owner = ObjectIdentifier(object)
        var gate = LunaHeldTabKeys()
        XCTAssertTrue(gate.accept(action: .new, owner: owner, keyCode: 17, repeated: false, now: 1))
        gate.release(keyCode: 3)
        XCTAssertTrue(gate.accept(action: .new, owner: owner, keyCode: 17, repeated: true, now: 1.2))
        gate.release(keyCode: 17)
        XCTAssertFalse(gate.accept(action: .new, owner: owner, keyCode: 17, repeated: true, now: 1.4))
    }

    func testAddedShortcutsDoNotConflictWithOtherDefaults() {
        for id in ["tabs.duplicate", "tabs.rename", "tabs.pin"] {
            let key = Command.named(id)?.baseKey
            XCTAssertNotNil(key)
            XCTAssertEqual(Command.all.filter { $0.baseKey == key }.map(\.id), [id])
        }
    }

    func testKeyboardCreatesDistinctBlankTabsAndHeldCloseStopsAtOne() {
        _ = NSApplication.shared
        let browser = Browser(record: WindowRecord())
        browser.welcoming = false
        browser.newsShowing = false
        defer { browser.closeAll() }
        let initial = browser.tabs.count
        for _ in 0..<4 { browser.keyboardNewTab() }
        XCTAssertEqual(browser.tabs.count, initial + 4)
        XCTAssertEqual(Set(browser.tabs.map(\.id)).count, browser.tabs.count)
        for _ in 0..<12 { browser.keyboardRepeatClose() }
        XCTAssertEqual(browser.tabs.count, 1)
        XCTAssertTrue(browser.active?.isBlank == true)
    }

    func testKeyboardPrivateTabsRemainPrivate() {
        _ = NSApplication.shared
        let browser = Browser(record: WindowRecord())
        browser.welcoming = false
        browser.newsShowing = false
        defer { browser.closeAll() }
        browser.newShyTab()
        let count = browser.tabs.count
        browser.keyboardNewTab()
        browser.keyboardNewTab()
        XCTAssertEqual(browser.tabs.count, count + 2)
        XCTAssertTrue(browser.active?.shy == true)
    }
}
