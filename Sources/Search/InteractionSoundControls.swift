import SwiftUI

/// A single searchable group under Appearance. Actual sound names rather
/// than invented labels; native controls, preview and per-event silence.
struct InteractionSoundControls: View {
    @ObservedObject var prefs: Preferences

    private var settings: InteractionSoundSettings { prefs.interactionSounds }

    private func bind<T>(_ key: WritableKeyPath<InteractionSoundSettings, T>) -> Binding<T> {
        Binding(get: { prefs.interactionSounds[keyPath: key] }, set: { value in
            var next = prefs.interactionSounds
            next[keyPath: key] = value
            prefs.interactionSounds = next
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Play interaction sounds").font(.system(size: 13))
                Spacer()
                Switch(on: bind(\.enabled)).accessibilityLabel("Play interaction sounds")
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Browser controls")
                    Spacer()
                    Switch(on: bind(\.controls)).accessibilityLabel("Browser control sounds")
                }
                HStack {
                    Text("Agent actions")
                    Spacer()
                    Switch(on: bind(\.agent)).accessibilityLabel("Agent action sounds")
                }
            }
            .font(.system(size: 12))
            .disabled(!settings.enabled)
            .opacity(settings.enabled ? 1 : 0.4)

            HStack(spacing: 10) {
                Image(systemName: "speaker.wave.1").font(.system(size: 12))
                    .accessibilityHidden(true)
                Slider(value: bind(\.volume), in: 0...1)
                    .tint(Palette.ink)
                    .accessibilityLabel("Sound volume")
                Text("\(Int(settings.gain * 100))%")
                    .font(.system(size: 12)).monospacedDigit()
                    .foregroundStyle(Palette.muted)
                    .frame(minWidth: 35, alignment: .trailing)
            }

            VStack(spacing: 2) {
                ForEach(InteractionCue.allCases) { cue in
                    HStack(spacing: 10) {
                        Text(cue.title).font(.system(size: 12))
                        Spacer(minLength: 4)
                        Menu {
                            Button {
                                select(nil, for: cue)
                            } label: {
                                if settings.sound(for: cue) == nil { Label("Off", systemImage: "checkmark") }
                                else { Text("Off") }
                            }
                            ForEach(cue.choices) { sound in
                                Button { select(sound, for: cue) } label: {
                                    if settings.sound(for: cue) == sound { Label(sound.title, systemImage: "checkmark") }
                                    else { Text(sound.title) }
                                }
                            }
                        } label: {
                            Text(settings.sound(for: cue)?.title ?? "Off")
                                .font(.system(size: 12, weight: .medium))
                                .lineLimit(1)
                        }
                        .menuStyle(.borderlessButton)
                        .accessibilityLabel("\(cue.title) sound")
                        .accessibilityValue(settings.sound(for: cue)?.title ?? "Off")
                        PreviewButton(cue: cue, sound: settings.sound(for: cue), gain: settings.gain)
                    }
                    .padding(.horizontal, 10)
                    .frame(minHeight: 36)
                }
            }
            .padding(4)
            .background(Palette.control, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            HStack {
                Text(settings.enabled ? "Verdant" : "Sounds off · Preview anytime")
                    .font(.system(size: 11)).foregroundStyle(Palette.muted)
                Spacer()
                Button("Reset") {
                    // Keep the user's master switch; reset only appearance/audio choices.
                    var value = InteractionSoundSettings()
                    value.enabled = settings.enabled
                    prefs.interactionSounds = value
                }
                .font(.system(size: 12))
                .buttonStyle(.plain)
                .foregroundStyle(Palette.ink)
            }
        }
        .foregroundStyle(Palette.ink)
        .padding(.vertical, 4)
    }

    private func select(_ sound: VerdantSound?, for cue: InteractionCue) {
        var next = settings
        next.select(sound, for: cue)
        prefs.interactionSounds = next
    }

    private struct PreviewButton: View {
        let cue: InteractionCue
        let sound: VerdantSound?
        let gain: Double
        @State private var hover = false
        var body: some View {
            Button {
                if let sound { InteractionAudio.shared.preview(sound, gain: gain) }
            } label: {
                Image(systemName: "play.fill")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Palette.ink)
                    .frame(width: 28, height: 28)
                    .background(hover ? Palette.wash : .clear, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(sound == nil || gain == 0)
            .opacity(sound == nil || gain == 0 ? 0.4 : 1)
            .onHover { hover = $0 && sound != nil && gain > 0 }
            .animation(Motion.quick, value: hover)
            .accessibilityLabel("Preview \(cue.title.lowercased()) sound")
            .help("Preview \(sound?.title ?? "sound")")
        }
    }
}
