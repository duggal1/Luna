# Custom UI validation — Luna

## Scope and acceptance
- The primary job is browsing; setup gets the user to a real tab with explicit sync choices, optional import and layout. No forced tutorial or mailing-list step.
- Browser-owned chrome, settings, popovers and optional developer tools must be drawn by Luna, not styled stock macOS controls. System authorization, Keychain, file dialogs, application menu bar, accessibility representations and third-party webpage controls remain platform-owned.
- Use the supplied Soft Surface System: neutral dark ceiling, filled capsules, diffuse inner lighting, no outer shadows or decorative borders; focus indicators are mandatory. Do not alter agent consent authority.
- UX studies inform hierarchy, not pixel colors or mock functionality. Keep the authoritative preferences and existing browser actions.
- Reference: shaders-studio/src/ui/controls.tsx (Scrubber, immediate pointer response, range snapping, numeric value, keyboard bounds, reduced motion).

## Inventory at baseline cd06cb5
| Area | Observed | Implementation status |
| --- | --- | --- |
| Settings glass + permission filter | SwiftUI Slider, Picker | migrated |
| Space gradient | native switch and slider | migrated |
| Theme tuning | native slider, Apple color panels | slider and opaque sRGB colour controls migrated |
| Welcome | four or five pages, lengthy shortcuts, newsletter | three pages, optional default browser, no newsletter step |
| Full DevTools slider | native slider, separately packaged | shared custom scrubber |
| Import profile, proxy, translation, recall, AI, routes | native menus | migrated to LunaChoice |
| Extensions | native menus and picker | selection controls migrated; extension actions remain |
| Context panel | native nested submenu | inline custom expansion |
| Agent consent | native checkboxes with trusted-event gates | custom checkboxes; exact fresh-click gates and anchors retained, native verification pending |
| Client certificates / space export | AppKit pop-up buttons | review security and export behavior |
| DevTools other controls | native picker/menu candidates and hairlines | incomplete audit |
| Browser tab / toolbar / address / sidebar / site cards | existing Luna components and legacy surfaces | full inventory and native visual review pending |

## Dropdown contract
The shared selector owns option rows, search for more than eight options, selection, neutral checkmark, Escape and keyboard movement. It still uses the platform popover host for dismissal and window placement. Verify that keyboard events reach the rows and that focus is restored on close.

## Repository-wide inventory
`python3 Tests/custom_ui_validation.py --inventory` emits JSON candidates with path, line and literal source. This is a lexical inventory, not automatic proof that every candidate is visible; review each candidate, including accessibility-only native controls and system dialogs. CI uploads the inventory and builds both DevTools packages as well as the app. Targeted regression tests guard migrated controls, first-run flow and consent gates. Remaining native context menus, AppKit accessory views and developer-tool-specific widgets are not yet accepted.

## Verification gate
1. Scan all compiled Swift frontend files, including package targets; distinguish visible native widgets from accessibility-only representations, system UI and webpage DOM. Record exact exceptions; do not blanket-suppress.
2. Verify all dropdown options, current value, disabled state, outside dismissal, Escape, keyboard navigation, VoiceOver, long lists, resize and both themes.
3. Verify scrubber clicks, drag beyond bounds, exact endpoints, snapping, keyboard Home/End/arrows, VoiceOver increment/decrement, disabled state and editing-end commit. No native rendering fallback.
4. First-run: sync choices survive skip/finish; import works, errors are real, layout selected persists, default-browser action requires system confirmation. No clipped content at minimum window. Existing preferences and returning users unaffected.
5. Native build and tests, screenshots at 1x/2x, light/dark, reduced motion/transparency, actual frame measurements. Source changes are not visual acceptance. Do not merge while build or security tests fail.

## Liquid motion and optical clarity pass
- Filled buttons, toggle tracks, active segments, consent actions and badges use the shared diffuse inner light. Primary action lighting stays visible on black; the pressed layer crossfades rather than animating a blur kernel. Bare navigation icons remain bare at rest.
- Motion: 90 ms press, 160 ms release, 120 ms hover, 240 ms selection, 340 ms page transition; all use the non-overshooting 0.16,1,0.3,1 curve, shortened for low-power mode where applicable. Respect both OS Reduce Motion and Luna's preference; direct drag must never lag behind input.
- Core bitmap glyphs use integer backing-pixel cells, anti-aliasing disabled. Distinguish left/right sidebars; do not map a search icon to a plus. Keep system/brand icons where they convey distinct meaning. Local grid alignment is not a guarantee of global alignment during animations.
- Import source selection resets the previous result, prevents concurrent setup changes during import, and uses a searchable choice. Step count replaces decorative dots. Theme scrubbers avoid duplicate labels/values.
- Acceptance requires screenshots at native 1x and 2x, pixel-grid inspection, actual mouse/keyboard and permission interaction, and real frame-time traces at 60 Hz. No claim of rendered visual quality or measured frame rate until those pass.
