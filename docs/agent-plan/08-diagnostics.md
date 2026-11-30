# 08 — Developer QA diagnostics and visual evidence

**Dependencies:** 01,03,04,06

**Integration:** branch from latest integrated main once dependencies land. For independent tests, use a separate branch. No merge before focused regression and native/transport CI are green.

## Implementation and acceptance

Add permission-scoped console/errors, navigation events and timing via supported WebKit APIs and narrowly scoped instrumented page script; explicitly mark unavailable network response bodies, cross-origin frame data and inspector-only details. Do not claim full CDP support or expose arbitrary DevTools execution. Add deterministic viewport, focus traversal, scroll and visual screenshot metadata. Capture redacted trace and evidence artifacts with document generation. Fixture seeds HTTP/JS failures, layout overflow, async errors, keyboard/focus and performance issues. Compare baseline and candidate using fixed viewport, cold/warm conditions. Report observed instrumentation limitations, not inferred FPS. Rollback gates diagnostics while ordinary browsing stays enabled.

## PR completion record

Record exact head SHA, build/CI results, test evidence, regressions, risk, and verified merge SHA. Missing or blocked verification remains explicit; this document is a plan, not a completed implementation.
