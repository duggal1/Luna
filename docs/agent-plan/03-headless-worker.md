# 03 — Dual presentation modes and native headless worker

**Dependencies:** 02 isolated profiles; 01 document scope

**Integration:** branch from latest integrated main once dependencies land. For independent tests, use a separate branch. No merge before focused regression and native/transport CI are green.

## Implementation and acceptance

Use WebKit and AppKit on the main actor. Separate browser model from presentation: a worker owns the page graph and isolated data store, a presentation adapter chooses foreground, background or supported headless mode. Existing PageRoom offscreen window is a starting point, not proof of production headlessness. Prototype a dedicated worker process launched with a signed app helper and authenticated inherited IPC; no personal window or test Bench commands. Do not use SEARCH_PROBE, fake consent or global focus APIs. Launch with explicit user-granted profile/mode; default to headless where verified, otherwise return capability_unavailable or explicitly requested offscreen mode. Keep WebKit in a hosted render surface only if required. Distinguish no visible window from no WindowServer; publish requirements. Expose actual mode, window visibility, viewport and capability support. Support explicit show/hide handoff, preserve same webview and navigation state, never raise focus without user action. Test starting with another app active, popup, JS dialogs and scrolling, redacted screenshot actual image pixels and viewport, zero normal-tab changes, background timers and input. Test sleep/wake, worker process death, host restart. Compare foreground and background identical fixture outcomes; measure latency and memory. Rollback gates worker launch and leaves original agent path available.

## PR completion record

Record exact head SHA, build/CI results, test evidence, regressions, risk, and verified merge SHA. Missing or blocked verification remains explicit; this document is a plan, not a completed implementation.
