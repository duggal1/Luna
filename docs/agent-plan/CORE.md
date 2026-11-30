# Luna — Core-first engineering plan

Date: 2026-11-30. Supersedes the execution order of the broader [roadmap](README.md), not its eventual goals. Keep [use_case.md](../../use_case.md) as the acceptance spec. The near-term release is one coding agent, one native browser, real work. No multi-agent broker, orchestration UI, multi-profile product, scheduling system or new engine until the single-agent gate passes.

## Architecture

```
Claude Code / Codex / OpenCode / generic harness
     |  one-command setup, portable skill, MCP or JSONL
     v
Shared schema validation + typed errors + bounded workflow driver
     |  authenticated local IPC, one authoritative consent grant
     v
Swift AgentControl -> PageScripts / PageHands -> WebKit
     |                   |                         |
     |                   observation and input     native navigation, files
     v
Observed outcomes, scoped artifacts and measured timings
```

The native engine is the authority for page ownership, consent, stop, input, file access and state. Adapter owns protocol framing and bounded orchestration, never implements browser behavior by API substitution. Keep current compatibility and first-use consent. A persistent basic authenticated browser context is necessary; a session-management product is not.

## Execution order and atomic PR acceptance

| Priority | Slice | Definition of done |
|---|---|---|
| P0 | Setup and discovery (PR #10 initial slice) | Real stdio handshake before config changes; one command per supported harness; detect missing binary, config conflict, stale registration and disabled browser; verify actual harness on a clean Mac account, idempotent second setup. No automatic authorization bypass. |
| P0 | Failure and verification contract (PR #11 initial slice) | Validate full inputs before mutating, no submission when fields mismatch, no next step after uncertain navigation or action; native tests for rejecting input and lost replies. |
| P0 | Native page identity and observation | Read/outline/locator uses owner, document generation and snapshot; stable role/name, visible text, semantic form labels, scrollable regions, popup/frame identity where supported; fresh observation required after navigation; test SPA re-render and stale handles. |
| P0 | Interaction reliability | Native actionability checks for click, typing, select, checkbox, keyboard, scroll, hover and drag; avoid fake JS click for normal pointer action; verify state; report unsupported capabilities rather than claim success. Test overlays, virtual lists, rich text, select/radio, keyboard and multiple tabs. |
| P0 | Native files | Scoped approved file upload and genuine download capture, atomic finalization, bytes/hash, no arbitrary filesystem paths; controlled CSV, image and interrupted transfer tests. Necessary for Clay and QA; no giant artifact service. |
| P0 | Basic auth and handoff | Same owned browsing context supports login/OAuth popups, secure human credential/passkey/MFA entry and resume; no credential leaks, no bypasses. Use approved test accounts and controlled identity fixture. |
| P0 | Background operations (PR #8 initial proof) | Existing offscreen WebKit path does not steal focus or add human tabs; screenshot verifies real pixels, redacts secret inputs; explicitly label WindowServer dependency. Add explicit visible handoff without introducing worker pools. |
| P1 | Latency and payload optimization | Measure baseline and candidate on same hardware; trace setup, IPC, locate, native input, settle, serialization separately; remove unnecessary round trips and fixed waits only after tests prove equivalence. Prefer semantic observation, small structured results and bounded run steps. |
| P1 | Real harness smoke and workflows | Independently execute same seeded task using Claude Code, Codex and OpenCode via Luna MCP, then approved live-site tests. No connector replacement, hardcoded site script or claim a fixture proves live compatibility. |

Each row may split into small coherent implementation/test PRs. Existing PR #8 must pass before merging; #6, #7 and #9 are already merged. All future branches use the latest integrated main and the atomic PR skill. Do not discard or overwrite concurrent work.

## Specific performance targets (proposed, not measured)

- Setup: one command after app install, no hand-editing config for supported default installations; repeat run does not overwrite unrelated entries. Report actual duration, target under 10 seconds of local execution excluding installation/user consent.
- Local discovery: p95 under 250 ms warm on target hardware; report cold start separately. No browser launch or permission prompt for catalog-only calls.
- Native read/locate: p95 under 150 ms on a fixed small loaded fixture, excluding page load and intentional rate limiting. Record payload bytes and p50/p95. No hard claim before measuring.
- Verified non-navigating action: p95 under 400 ms on same fixture, excluding site asynchronous work. Report actual dispatch/settle latency, errors, queue time and cost; do not shrink correctness checks to hit a number.
- Reference orders dashboard: <= 1 harness tool call after consent for bounded batch, zero screenshots; verify rows and total 4125 USD cents. Compare elapsed time, per-step timing and payload. Use real agent runs for generalization and avoid fixture-specific tricks.
- Offscreen: no visible foreground tab changes or key-window theft; same observable outcome as visible execution. Benchmark screenshots separately.
- Reliability: Step 0 >=95% eligible fixture runs per harness, >=4/5 per scenario; Step 1 >=90%, zero unauthorized effects/leaks/duplicate irreversible operations. Retain all failures and untested cases in report; separate provider blockers and live tests.

## Test gates

1. Linux transport/setup tests validate framing, schema, configuration preservation, incorrect values, failure recovery and protocol compatibility.
2. macOS build and native fixture tests validate actual WebKit, not mocks. Add focused tests to existing suite; keep CI runtime measured.
3. Clean Mac with actual supported harness executables: install app, one-command setup, native consent, browse unfamiliar layout, verify artifact, repeat after restart; record version and OS. Do not claim this from a mock client.
4. Step 0 reference: permitted authenticated Clay-style fixture with registration/authorization, onboarding, table, filter, enrichment state, real CSV download. Separately verify authorized live integration where permitted. Step 1 cross-app chain uses actual exported CSV and controlled mailbox. Step 2 QA as next milestone.
5. No release claim without verified evidence, safe failure behavior and baseline/candidate benchmark. Keep broader roadmap deferred until this gate is met.

## Explicit non-goals

No browser engine rewrite, no new Electron/Chromium runtime, no multi-agent scheduler, no parallel browser fleet, no agent chat, no distributed persistent task ledger, no unrelated UI redesign, no support for thousands of concurrent live tabs, no optimizing for tool count. Small security and state integrity work remains in scope whenever it is necessary for the core path.

## Completion record

Record PR URL, head SHA, actual Linux/native test status, benchmark results where relevant, merge SHA and known gaps. A promoted PR is not a merged PR. No claims of flawless operation from a single successful fixture.
