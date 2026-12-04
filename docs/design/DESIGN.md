# Luna — authoritative surface system (2026-12-04)

The user's December 4 correction overrides the older generic dark nesting law: **each nested dark surface gets lighter, never darker**. This is the canonical Luna-specific rule, not a theme preference to reverse later.

| Dark level | Hex | Role |
|---|---|---|
| Black | #000000 | canvas |
| Neutral 950 | #0A0A0A | card, button on canvas |
| Neutral 925 | #101010 | canvas button hover, control in card |
| Neutral 915 | #131313 | opened popover/dropdown |
| Neutral 910 | #141414 | nested button hover / selection |
| Neutral 900 | #171717 | absolute nominal floating surface ceiling |

915 is a custom interpolation; the ambiguous requested nested hover notation is interpreted as 910. Inner shadows add diffuse depth; no crisp lines, outer shadows or bright inverted selection. Text is exempt from the surface ceiling. Blur is a translucent effect, so composited colors depend on the backdrop. In light mode retain the cool off-white canvas and light surface palette. Preserve user accessibility and permission explanations.

## Native interaction
- Adapt Lumen's FloatingGlass.swift: active, non-emphasized .popover material, native compositor, no screen capture. Use within-window blur for address overlay and floating sidebar; background window glass uses behind-window material. Respect Reduce Transparency and Reduce Motion.
- Use diffuse inner shadows, clear selected states, hand cursor on interactive controls, 0.98 press scale, 90/160ms press/release, 120ms hover, no bounce.
- Draw original grid glyphs for common navigation. Keep site logos and semantic accessibility labels. Expand the icon set without replacing unrelated functionality.
- Bundled Sound-Library cues: click-soft-contact (Kenney CC0) and classic-hover. Enabled for untouched settings; persistent mute under Settings > General. Existing explicit choices are preserved. No audio from programmatic changes, no loud autoplay.
- Short onboarding: sync and data permissions remain explicit, no walls of prose; progressive disclosure for settings.
- Command-B toggles full sidebar visibility; Command-Option-I opens built-in mobile viewport preview. Control-Tab walks tabs, Option-Tab switches recent tabs; Command-Shift-R reloads from origin, Command-D bookmarks, Command-Shift-B toggles bookmark bar.
- Native WebKit viewport preview, not real iOS/Safari or Chrome/Blink engine verification. iPhone 13, 16, 16 Pro Max, SE.
- Root tab/column context menus use a Luna-owned frosted panel. Preserve actions, keyboard and accessibility; nested native submenus and other legacy menus remain migration work.

## Compact surface lighting
- Filled buttons and badges use the same native LunaSurface renderer as panels. Compact badges have two 4-point diffuse insets; secondary controls use recessed lighting and primary actions have distinct raised light. No exterior shadow, ring or crisp stroke on badges.
- Bare toolbar icons remain bare at rest; hover/selected fills receive inner lighting. Disabled buttons retain the existing 40% opacity and no inset. Keep badge counts, hit testing, accessibility labels and the existing Luna-specific palette.
- Validate visible depth at 1x and 2x in both themes, including compact badges, hover, press, disabled and selected states. Source checks are not proof of rendered depth.

## Release gates
Capture native screenshots for both themes, all onboarding pages, populated and blank tabs, folded sidebar, active webpage/address overlay, settings, dropdowns, right-click actions and mobile viewport. Check actual viewport in JS; test shortcut focus while editing and browsing; verify clicks, hover, sound mute persistence, menu dismissal, 60 FPS on target hardware and reduced transparency/motion. Source edits alone are not evidence of passing these gates.

## Device preview shell
Native `LunaIPhoneFrame` follows the supplied React/SVG reference using concentric filled shapes and no strokes (both appearances), no external shadow. Dark physical device shell #27272A over black; light shell black. The device casing is not a browser surface. The complete frame scales to fit the available preview area without outer scrolling. Modern devices use an island, older notched phones a notch, and SE a home-button region. The decorative top and bottom sit outside the exact logical WebKit viewport; no simulated green recording indicator. Presets cover 13–17 families, Air, and SE, with scrollable selection and dimensions. Logical sizes referenced from https://iosref.com/res and https://www.webmobilefirst.com/devices/brands/apple/. This is a desktop WebKit responsive preview: it does not emulate mobile browser bars, safe-area CSS values, DPR, touch input, or an iOS user agent. Native visual and JS viewport tests are required.

## Keyboard repeat and tab motion
Command-T (or its assigned shortcut) creates a real tab on the initial press and repeated OS key-down events, including private tabs without crossing privacy boundaries. No repeating timer or queued work after release. A shared repeat gate binds the hold to the originating browser and key; it caps repeats to about eight operations per second, and consumes unmatched repeats. Command-W uses normal close behavior on a discrete press; held repeats stop at the final blank, saved pins, or agent-owned tabs rather than closing another window. Command-Shift-T repeats reopen. Control-Tab and Control-Shift-Tab traverse tabs. Command-B and Command-Option-I are one-shot toggles; holding them must not flicker. The plus button retains floating search. Tab transitions use 98% entry scale, opacity-only exit, 90ms press and 160ms release; Reduce Motion makes these immediate. Native visual and sustained-rate validation are separate from unit coverage.

Custom one-shot shortcuts: ⌥⌘T duplicates, ⌥⇧⌘R renames, ⌥⇧⌘P pins/unpins. They are editable in Settings. Held-key state invalidates on release or modifier changes. No delayed tab operations are scheduled.

## Part 1: settings and browser surfaces
- Keep vertical settings navigation and the existing settings index, persisted values, permission explanations and advanced routes. Render concise title/control rows; move explanatory copy into help and accessibility hints rather than deleting its meaning. Use a Luna Beta badge and the actual installed version.
- Blue is the selected-control accent, including switches and segmented choices; site permission semantics remain distinct. Filled controls and badges receive diffuse native inner lighting. Use LunaChoice for migrated dropdowns, bitmap glyphs for navigation, and native focus semantics. System color/file pickers and remaining specialist panels are not yet migrated.
- Hovered web tabs expose Pin and Close independently; existing pin storage and shortcut behavior remain authoritative. Private and agent-only tabs cannot be pinned. Bookmark clicks save directly; management remains available separately. Bottom settings is a real settings route.
- Art family: eight persisted Shaders Studio pigment presets (Daylight, Sunrise, Sunset, Golden hour, Night, Blue night, Purple night, Mist). Port the source material from shaders-studio/src/render/art.ts, with palette provenance in LunaHomeArt.swift. Render static Metal images with a bounded cache; no continuous animation. Shader failure is reported rather than substituted with unrelated artwork.
- Release review must include rendered light/dark settings, keyboard and VoiceOver paths, physical preview fit and WebKit viewport dimensions, menu actions, GPU compilation and actual GPU/CPU frame timings. Source assertions do not establish visual fidelity or performance.
