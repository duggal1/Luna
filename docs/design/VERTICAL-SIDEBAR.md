# Vertical sidebar rebuild
## Purpose
Reach a page quickly. Persistent pins occupy stable compact tiles above open tabs; existing bookmark folders, spaces, splits and drag/drop retain their semantics. Pin, Bookmark and Inspect are contextual actions. No subtitles or repeated copy. Aside supplies only the three-column grid structure, not Luna's palette or appearance.
## Contracts
- Use Luna's palette, inner lighting and motion. Two or three columns as width permits, one in icon-only mode; stable row-major slots, no stretched final row.
- Pin is a durable tab in its space. Bookmark is a URL in the profile's bookmark store; never conflate them or silently delete either.
- Existing navigation is default. Optional hover or fixed horizontal navigation bar must keep one set of controls, support keyboard editing and explicit keep-open, use bounded frosted material and never resize WebKit on hover.
- Preserve ordinary horizontal mode, existing selection, drag targets, space switching and agent isolation. Reuse the existing windowed column rendering.
## Acceptance
Test 1–12 pins, two/three-column transitions, drag and restore, bookmark folders and duplicates, private/agent tabs, inspection of the exact page, hover/fixed toolbar and extension menus, keyboard and accessibility, reduced motion/transparency, both sidebar sides and fullscreen. Capture native 1x/2x screenshots. Benchmark 10/100/500 tabs, p50/p95 tab switch latency, hover row body counts and 60Hz frame times against main. No measured performance claims until tested.

## Implementation notes
Stable layout is shared by live grid, previews and drag geometry. The sidebar bookmark grid is independently opt-in; ordinary bookmarks retain their last folder and can be explicitly pinned. Existing navigation stays default. Clicking the extension control in hover mode keeps its anchor alive until the user unpins the toolbar. Native security dialogs, webpage controls and specialist extension-owned content are not in scope; other remaining stock menus require a separate inventory. The test suite contains geometry and preference regression coverage, not evidence of rendered motion or speed.
