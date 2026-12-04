import SwiftUI
import XCTest
@testable import Search

final class LunaMobileFrameTests: XCTestCase {
    func testLogicalDevicePresets() {
        XCTAssertEqual(LunaMobileDevice.allCases.count, 23)
        XCTAssertEqual(LunaMobileDevice.iPhone17ProMax.size, CGSize(width: 440, height: 956))
        XCTAssertEqual(LunaMobileDevice.iPhone17Pro.size, CGSize(width: 402, height: 874))
        XCTAssertEqual(LunaMobileDevice.iPhone17.size, CGSize(width: 402, height: 874))
        XCTAssertEqual(LunaMobileDevice.iPhoneAir.size, CGSize(width: 420, height: 912))
        XCTAssertEqual(LunaMobileDevice.iPhone17e.size, CGSize(width: 390, height: 844))
        XCTAssertEqual(LunaMobileDevice.iPhone16ProMax.size, CGSize(width: 440, height: 956))
        XCTAssertEqual(LunaMobileDevice.iPhone16Pro.size, CGSize(width: 402, height: 874))
        XCTAssertEqual(LunaMobileDevice.iPhone16Plus.size, CGSize(width: 430, height: 932))
        XCTAssertEqual(LunaMobileDevice.iPhone16.size, CGSize(width: 393, height: 852))
        XCTAssertEqual(LunaMobileDevice.iPhone16e.size, CGSize(width: 390, height: 844))
        XCTAssertEqual(LunaMobileDevice.iPhone15ProMax.size, CGSize(width: 430, height: 932))
        XCTAssertEqual(LunaMobileDevice.iPhone15Pro.size, CGSize(width: 393, height: 852))
        XCTAssertEqual(LunaMobileDevice.iPhone15Plus.size, CGSize(width: 430, height: 932))
        XCTAssertEqual(LunaMobileDevice.iPhone15.size, CGSize(width: 393, height: 852))
        XCTAssertEqual(LunaMobileDevice.iPhone14ProMax.size, CGSize(width: 430, height: 932))
        XCTAssertEqual(LunaMobileDevice.iPhone14Pro.size, CGSize(width: 393, height: 852))
        XCTAssertEqual(LunaMobileDevice.iPhone14Plus.size, CGSize(width: 428, height: 926))
        XCTAssertEqual(LunaMobileDevice.iPhone14.size, CGSize(width: 390, height: 844))
        XCTAssertEqual(LunaMobileDevice.iPhone13ProMax.size, CGSize(width: 428, height: 926))
        XCTAssertEqual(LunaMobileDevice.iPhone13Pro.size, CGSize(width: 390, height: 844))
        XCTAssertEqual(LunaMobileDevice.iPhone13.size, CGSize(width: 390, height: 844))
        XCTAssertEqual(LunaMobileDevice.iPhone13Mini.size, CGSize(width: 375, height: 812))
        XCTAssertEqual(LunaMobileDevice.iPhoneSE.size, CGSize(width: 375, height: 667))
    }

    func testDecorativeShellDoesNotConsumeViewport() {
        for device in LunaMobileDevice.allCases {
            XCTAssertEqual(device.shellSize.width - 2 * device.bezel, device.width)
            XCTAssertEqual(device.shellSize.height - device.topChrome - device.bottomChrome, device.height)
        }
        XCTAssertEqual(LunaMobileDevice.iPhone13.cutout, .notch)
        XCTAssertEqual(LunaMobileDevice.iPhone16.cutout, .island)
        XCTAssertEqual(LunaMobileDevice.iPhone17.cutout, .island)
        XCTAssertEqual(LunaMobileDevice.iPhoneSE.cutout, .homeButton)
    }
}
