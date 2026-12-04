import XCTest
import AVFoundation
@testable import Search

@MainActor
final class LunaSoundTests: XCTestCase {
    func testNativeAudioDecoderLoadsBothLibraryCues() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for (name, duration) in [("click-soft-contact", 0.044), ("classic-hover", 0.250)] {
            let url = root.appendingPathComponent("Assets/Sounds/\(name).wav")
            let player = try AVAudioPlayer(contentsOf: url)
            XCTAssertEqual(player.duration, duration, accuracy: 0.001)
            XCTAssertEqual(player.numberOfChannels, 1)
        }
    }

    func testMuteChoicePersists() {
        let key = LunaSounds.key
        let before = Store.settings.object(forKey: key)
        let sounds = LunaSounds.shared
        let old = sounds.enabled
        defer {
            sounds.enabled = old
            Store.settings.set(before, forKey: key)
        }
        sounds.enabled = false
        XCTAssertFalse(Store.settings.bool(forKey: key))
        sounds.enabled = true
        XCTAssertTrue(Store.settings.bool(forKey: key))
    }
}
