import AppKit
import AVFoundation
import WebKit

enum InteractionCue: String, CaseIterable, Identifiable {
    case click, hover, typing, focus
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var choices: [VerdantSound] {
        switch self {
        case .click: return [.softContact, .dryClick]
        case .hover: return [.crossing, .focus]
        case .typing: return [.keyStrike, .spaceStrike]
        case .focus: return [.focus, .confirmChoice]
        }
    }
    var interval: TimeInterval {
        switch self {
        case .click: return 0.075
        case .hover: return 0.16
        case .typing: return 0.11
        case .focus: return 0.18
        }
    }
}

enum InteractionSoundScope { case controls, agent }

struct InteractionSoundSettings: Codable, Equatable {
    static let key = "interaction.sounds"
    var enabled = false
    var controls = true
    var agent = true
    var volume = 0.35
    var choices: [String: String] = [:]

    func sound(for cue: InteractionCue) -> VerdantSound? {
        guard let raw = choices[cue.rawValue] else { return cue.choices.first }
        if raw == "off" { return nil }
        guard let value = VerdantSound(rawValue: raw), cue.choices.contains(value) else { return cue.choices.first }
        return value
    }

    mutating func select(_ sound: VerdantSound?, for cue: InteractionCue) {
        choices[cue.rawValue] = sound.flatMap { cue.choices.contains($0) ? $0.rawValue : nil } ?? "off"
    }

    var gain: Double { volume.isFinite ? min(1, max(0, volume)) : 0.35 }

    func allows(_ scope: InteractionSoundScope, _ cue: InteractionCue, visible: Bool) -> Bool {
        enabled && visible && gain > 0 && sound(for: cue) != nil && (scope == .agent ? agent : controls)
    }

    static func read(_ data: Data?) -> Self {
        guard let data, var value = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        value.volume = value.gain
        return value
    }

    var encoded: Data? { try? JSONEncoder().encode(self) }
}

/// One short-lived native audio voice. Never intercept input, start a
/// global event monitor, open a microphone, fetch assets, or run a loop.
@MainActor
final class InteractionAudio {
    static let shared = InteractionAudio()
    private var players: [VerdantSound: AVAudioPlayer] = [:]
    private var active: AVAudioPlayer?
    private var last: [InteractionCue: TimeInterval] = [:]
    private var generation = 0

    func invalidate() {
        generation += 1
        active?.stop()
        active = nil
        last.removeAll()
    }

    func settingsChanged(_ value: InteractionSoundSettings) {
        invalidate()
        if value.enabled && !Store.testing {
            // Decode only the selected tiny assets, outside input dispatch.
            let chosen = Set(InteractionCue.allCases.compactMap { value.sound(for: $0) })
            let ticket = generation
            DispatchQueue.main.async { [weak self] in
                guard let self, self.generation == ticket else { return }
                for sound in chosen { _ = self.player(sound) }
            }
        }
    }

    func controls(_ cue: InteractionCue) {
        guard !Store.testing else { return }
        let ticket = generation
        DispatchQueue.main.async { [weak self] in
            guard let self, self.generation == ticket else { return }
            self.emit(cue, scope: .controls, visible: NSApp.isActive)
        }
    }

    func agent(_ cue: InteractionCue, on web: WKWebView) {
        guard !Store.testing else { return }
        let ticket = generation
        DispatchQueue.main.async { [weak self, weak web] in
            guard let self, let web, self.generation == ticket,
                  let stage = web.superview as? StageView else { return }
            self.emit(cue, scope: .agent, visible: stage.showsAgentPage(web) && web.window?.occlusionState.contains(.visible) == true)
        }
    }

    private func emit(_ cue: InteractionCue, scope: InteractionSoundScope, visible: Bool) {
        let settings = Shared.prefs.interactionSounds
        guard settings.allows(scope, cue, visible: visible), let sound = settings.sound(for: cue) else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if let before = last[cue], now - before < cue.interval { return }
        // Hover must not interrupt actual input or an explicit preview.
        if cue == .hover && active?.isPlaying == true { return }
        last[cue] = now
        play(sound, gain: settings.gain)
    }

    /// Explicit audition is allowed with the master disabled.
    func preview(_ sound: VerdantSound, gain: Double) {
        guard gain.isFinite, gain > 0 else { return }
        invalidate()
        play(sound, gain: min(1, gain))
    }

    private func player(_ sound: VerdantSound) -> AVAudioPlayer? {
        if let ready = players[sound] { return ready }
        guard let data = sound.data, let audio = try? AVAudioPlayer(data: data) else { return nil }
        audio.numberOfLoops = 0
        audio.prepareToPlay()
        players[sound] = audio
        return audio
    }

    private func play(_ sound: VerdantSound, gain: Double) {
        guard let audio = player(sound) else { return }
        active?.stop()
        audio.currentTime = 0
        // Keep peaks conservative even at 100%; the files retain source PCM.
        audio.volume = Swift.Float(gain * 0.65)
        active = audio
        audio.play()
    }
}
