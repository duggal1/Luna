# Native agent pointer

One non-interactive native overlay beside the currently presented WebKit page. Reports actual click coordinates, field input/focus and element scroll. Navigation and untargeted scroll remove old positions. Keyboard actions without a spatial target do not fabricate a location. Hidden or unhosted pages do not create a window. Stop, idle, tab changes and detachment clear the marker; a 1.4-second expiry removes stale positions. Input never waits on animation. Reduced Motion disables travel and click fading. The system cursor is unchanged; no DOM injection, new permissions or external assets.

## Finrow vectors

Original [cursor.tsx](https://github.com/duggal1/Finrow/blob/main/components/marketing/cursor.tsx) blob b43f2428f9de283bd85a71ebf3ac94037cacdf6f: arrow, HAND, GRAB and finger details. [globe.svg](https://github.com/duggal1/Finrow/blob/main/public/globe.svg) blob 567f17b0d7c7fb662c16d4357dd74830caf2dccb. SVG sources preserved in cursors/. Paths converted at authoring time into native CoreGraphics commands; elliptical globe arcs approximated with cubic segments. Light body #FFFFFF, dark #0A0A0A, blue #2563EB / #60A5FA, restrained shadow and globe bead. No ring.

## Acceptance

Native tests: same coordinate mapping as input, unhosted suppression, hit-test pass-through and actual vector rendering in all six appearance/mode combinations. CI uploads PNGs. Manual foreground and split-pane review is still needed: verify click targeting, tab/Stop cleanup, motion and the absence of the overlay from WebKit snapshots. No system-wide computer-use control is introduced.
