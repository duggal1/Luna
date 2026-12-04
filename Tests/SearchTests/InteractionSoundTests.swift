import AVFoundation
import XCTest
@testable import Search

@MainActor
final class InteractionSoundTests: XCTestCase {
    override class func setUp() {
        TestWorld.enter()
        super.setUp()
    }

    func testEveryOriginalCueDecodes() throws {
        for sound in VerdantSound.allCases {
            let bytes = try XCTUnwrap(sound.data)
            XCTAssertGreaterThan(bytes.count, 44)
            XCTAssertEqual(String(data: bytes.prefix(4), encoding: .ascii), "RIFF")
            let player = try AVAudioPlayer(data: bytes)
            XCTAssertGreaterThan(player.duration, 0.02, sound.title)
            XCTAssertLessThan(player.duration, 0.5, sound.title)
            XCTAssertEqual(player.numberOfChannels, 1)
        }
    }

    func testPolicyAndSerialization() {
        var settings = InteractionSoundSettings()
        XCTAssertFalse(settings.allows(.agent, .click, visible: true))
        settings.enabled = true
        XCTAssertTrue(settings.allows(.agent, .click, visible: true))
        XCTAssertFalse(settings.allows(.agent, .click, visible: false))
        settings.agent = false
        XCTAssertFalse(settings.allows(.agent, .click, visible: true))
        XCTAssertTrue(settings.allows(.controls, .click, visible: true))
        settings.select(nil, for: .hover)
        XCTAssertFalse(settings.allows(.controls, .hover, visible: true))
        settings.select(.dryClick, for: .click)
        XCTAssertEqual(settings.sound(for: .click), .dryClick)
        settings.volume = 0
        XCTAssertFalse(settings.allows(.controls, .click, visible: true))
        XCTAssertEqual(InteractionSoundSettings.read(settings.encoded), settings)
        XCTAssertEqual(InteractionSoundSettings.read(Data("bad".utf8)), InteractionSoundSettings())
        XCTAssertTrue(SettingsIndex.find("interaction sounds").contains { $0.id == "interaction.sounds" })
    }

    func testPreferencesPersistWithoutEnablingConsent() {
        let key = InteractionSoundSettings.key
        let saved = Store.settings.object(forKey: key)
        defer { Store.settings.set(saved, forKey: key) }
        Store.settings.removeObject(forKey: key)
        let prefs = Preferences()
        let consent = prefs.agents
        XCTAssertFalse(prefs.interactionSounds.enabled)
        var next = prefs.interactionSounds
        next.enabled = true
        next.select(.dryClick, for: .click)
        next.volume = 0.2
        prefs.interactionSounds = next
        XCTAssertEqual(Preferences().interactionSounds, next)
        XCTAssertEqual(prefs.agents, consent)
    }
}
