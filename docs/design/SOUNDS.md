# Verdant interaction sounds

Source: [duggal1/Sound-Library](https://github.com/duggal1/Sound-Library), `public/sounds/collection/manifest.json`. Exact source WAV bytes embedded as base64 in `VerdantSound.swift`, with no DSP changes. These seven assets are CC0 1.0. No preview-only Mechvibes or unlicensed website recordings included.

| Asset | Git blob | Creator / source take |
|---|---|---|
| [click-dry](https://github.com/duggal1/Sound-Library/blob/main/public/sounds/collection/click-dry.wav) | `e978e7a687b74b891be9809d25f980550776009c` | Kenney, click3.wav |
| [click-soft-contact](https://github.com/duggal1/Sound-Library/blob/main/public/sounds/collection/click-soft-contact.wav) | `9bf759e0e37b394dc2498fb5a168501c5ee25b09` | Kenney, click1.wav |
| [hover-crossing](https://github.com/duggal1/Sound-Library/blob/main/public/sounds/collection/hover-crossing.wav) | `ff6bbe2405dcc01a43d3a82ebb83299681f2e483` | Kenney, rollover2.wav |
| [hover-focus](https://github.com/duggal1/Sound-Library/blob/main/public/sounds/collection/hover-focus.wav) | `befb6589958dd43214f0091e33db36f5be3c3c9e` | Kenney, rollover4.wav |
| [key-a](https://github.com/duggal1/Sound-Library/blob/main/public/sounds/collection/key-a.wav) | `c09e155e015e58c2c5e5f2ed9bf3bc9906c1ae38` | unicaegames, Human Typing/human_vel-007.wav (48 kHz mono frames 45072–49632) |
| [key-space](https://github.com/duggal1/Sound-Library/blob/main/public/sounds/collection/key-space.wav) | `748c8510620dc90e9e8d294578b15870f8fbfa4c` | unicaegames, Single Keys/keypress-010.wav |
| [confirm-choice](https://github.com/duggal1/Sound-Library/blob/main/public/sounds/collection/confirm-choice.wav) | `697048f294bbd30f29c1a38749d19b4dbeca659b` | Kenney, Audio/confirmation_001.ogg |

The source marks its subjective listening reviews pending. Native decoding tests verify data format and duration, not perceived quality.

## UX and playback

Appearance → Interaction sounds: master switch (off by default), independent agent/browser-controls switches, volume, four cue choices with Off and explicit preview, Reset. The row is nested under Appearance and indexed for find without increasing the row budget. The audio implementation plays a single short native AVAudioPlayer voice; rate-limited, no loops, no global event monitor, no network, no audio permissions. Agent feedback only for actual native mouse-down, dispatched keyboard input, verified field writes and focus; no invented agent hover or task-completion audio. Native rail hover and navigation/segmented selection clicks are instrumented; this does not capture arbitrary webpage sounds or global mouse/keyboard actions. The user may audition while muted by master (volume zero still mutes). Stop/idle or tab change invalidates queued cues. Maintain visible focus and semantic selection; replace cosmetic settings outlines with surfaces and a checkmark. Native decoding and preference/policy checks do not prove listening quality or physical latency.

The shared native browser Door control (including Back, Forward, Reload and common sidebar buttons) emits click and hover only when enabled. Native settings search focus has a focus cue. Audio additionally requires the agent window to be visibly unoccluded. The same action never emits competing focus and typing cues in the same dispatch.
