# Luna appearance

Purpose: keep the website as the primary working surface. The agent permission request is the only action that earns a raised panel. The ordinary browser chrome stays quiet; active agents and permission requests use blue as a semantic signal rather than coloring every control.

## Native semantic tokens

| Role | Light | Dark |
|---|---|---|
| Canvas | #FFFFFF | #0A0A0A |
| Frame / rail | #FAFAFA | #000000 |
| Control | #F5F5F5 | #111111 |
| Raised permission panel | #FFFFFF | #171717 |
| Ink | #000000 | #F5F5F5 |
| Secondary text | #525252 | #A3A3A3 |
| Structural divider | #E6E6E6 | #262626 |
| Agent activity | #2563EB | #60A5FA |

Use Palette for both AppKit and SwiftUI. Resolve through the existing Look (Light, Dark, System) machinery, never a second theme flag. Preserve chosen wallpaper, space colors, custom glass settings, web content and accessibility preferences. Native system fonts remain: no web-font dependency or layout shifts. Keep existing browser geometry, keyboard commands, permissions, and WebKit execution.

## Interaction

Use neutral capsules for actions, borderless material for agent status; stronger ink for identity. A distinct working/idle glyph and accessible state accompany the color. Permission panels use a single 20pt radius, 20pt padding and restrained elevation; native click guards remain unchanged. Use the existing reduced-motion-aware Motion functions. No loops, glow or animation on idle. Keep all security disclosure and click targets. Increased contrast may add an outline for accessibility.

## Review matrix

Normal (no agent), waiting for consent, active, idle, always allowed, narrow column, icon-only column, top tab strip, glass and solid, light/dark/system. The existing AgentCardTests renders solid/glass light/dark variants at the normal and narrow column widths; check that Stop stays present. Palette tests check exact sRGB ground and activity colors and contrast ratios. CI stores the rendered images for human review. Do not equate pixel generation with visual approval. Permission/stop semantics remain covered by existing native runtime gates.

References: user's Dark Funnel design specification (adapted, not literal website layout); [UX taste](https://github.com/duggal1/design-taste-skills/blob/main/ux-taste.md), [TASTE](https://github.com/duggal1/design-taste-skills/blob/main/TASTE.md).
