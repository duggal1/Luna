import AppKit
import WebKit
import XCTest
@testable import Search

@MainActor
final class AgentWorkspaceTests: XCTestCase {
    func testLeaseIsBoundToExactDocumentAndExpires() {
        let view = NSObject()
        let other = NSObject()
        let id = UUID()
        let lease = AgentTabLease(tabID: id, generation: 4, viewID: ObjectIdentifier(view), mode: .observe, expiresAt: 100)
        XCTAssertTrue(lease.permits(tabID: id, generation: 4, viewID: ObjectIdentifier(view), now: 99, driving: false))
        XCTAssertFalse(lease.permits(tabID: id, generation: 4, viewID: ObjectIdentifier(view), now: 99, driving: true))
        XCTAssertFalse(lease.permits(tabID: UUID(), generation: 4, viewID: ObjectIdentifier(view), now: 99, driving: false))
        XCTAssertFalse(lease.permits(tabID: id, generation: 5, viewID: ObjectIdentifier(view), now: 99, driving: false))
        XCTAssertFalse(lease.permits(tabID: id, generation: 4, viewID: ObjectIdentifier(other), now: 99, driving: false))
        XCTAssertFalse(lease.permits(tabID: id, generation: 4, viewID: ObjectIdentifier(view), now: 100, driving: false))
        let control = AgentTabLease(tabID: id, generation: 4, viewID: ObjectIdentifier(view), mode: .control, expiresAt: 100)
        XCTAssertTrue(control.permits(tabID: id, generation: 4, viewID: ObjectIdentifier(view), now: 99, driving: true))
    }

    func testWorkspaceStoresAreSeparateAndEphemeral() {
        let a = AgentWorkspace(), b = AgentWorkspace()
        defer { a.stop(); b.stop() }
        XCTAssertFalse(a.store.isPersistent)
        XCTAssertFalse(b.store.isPersistent)
        XCTAssertFalse(a.store === b.store)
        XCTAssertFalse(a.store === WKWebsiteDataStore.default())
        XCTAssertTrue(a.tabs.isEmpty)
        XCTAssertTrue(b.tabs.isEmpty)
    }

    func testCookieStoresDoNotShareActualValues() async throws {
        let a = AgentWorkspace(), b = AgentWorkspace()
        defer { a.stop(); b.stop() }
        let name = UUID().uuidString
        let cookie = try XCTUnwrap(HTTPCookie(properties: [
            .name: name, .value: "workspace-a", .domain: "example.invalid", .path: "/"
        ]))
        await a.store.httpCookieStore.setCookie(cookie)
        let fromA = await a.store.httpCookieStore.allCookies()
        let fromB = await b.store.httpCookieStore.allCookies()
        XCTAssertTrue(fromA.contains { $0.name == name && $0.value == "workspace-a" })
        XCTAssertFalse(fromB.contains { $0.name == name })
    }

    func testSavedProfileRegistryAndLease() throws {
        let vault = MemoryVault()
        let id = try AgentProfiles.resolve(vault)
        XCTAssertEqual(try AgentProfiles.resolve(vault), id)
        let other = try AgentProfiles.resolve(MemoryVault())
        XCTAssertNotEqual(id, other)
        let lease = try AgentProfileLease(id: id)
        try withExtendedLifetime(lease) {
            XCTAssertThrowsError(try AgentProfileLease(id: id))
            XCTAssertNoThrow(try AgentProfileLease(id: other))
        }
        let corrupt = MemoryVault(Data("invalid".utf8))
        XCTAssertThrowsError(try AgentProfiles.resolve(corrupt))
        XCTAssertEqual(corrupt.data, Data("invalid".utf8))
        let workspace = AgentWorkspace(profile: id)
        defer { workspace.stop() }
        XCTAssertTrue(workspace.store.isPersistent)
        XCTAssertFalse(workspace.store === WKWebsiteDataStore.default())
    }

    func testStopPreventsFurtherOpening() {
        let workspace = AgentWorkspace()
        workspace.stop()
        XCTAssertThrowsError(try workspace.open(URL(string: "https://example.invalid")!))
        XCTAssertTrue(workspace.tabs.isEmpty)
    }
}
