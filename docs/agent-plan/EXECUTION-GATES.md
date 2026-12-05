# Luna agent-native execution: release contract

Based on use_case.md (Steps 0–2). The harness owns reasoning; native Luna owns browsing, authorization, page identity, and evidence. The default execution mode is isolated offscreen WebKit. Human browsing is not an execution fallback. Scope: all 23 scenarios, not just the orders fixture. Do not claim external site support from mocked MCP responses.

## Sequence and acceptance

| Slice | Implementation contract | Native acceptance |
|---|---|---|
| A: transport and artifacts | MCP/JSONL shared validated commands; page/document-bound handles; finite deadlines; real file transfer with scoped IDs, bounded payloads and SHA-256. Explicit file bytes only; no arbitrary path reader. | WebKit downloads a known CSV; exported bytes/hash match independent server oracle. Native upload changes a file input and the page reads expected bytes. Reject invalid targets/oversize, stale handles and cross-session artifact IDs. |
| B: persistent identity | Human-created named profile backed by WebKit persistent store UUID; authorization explicitly binds a selected profile to verified harness identity. One exclusive owner lease per profile, crash-safe lock, no personal store, no cookie export or arbitrary UUID selection. Fresh ephemeral remains default. | Create two profiles with distinct server cookie markers, close and restart worker and host, recover each; unauthorized selection rejected, same-profile lease conflict denied, revoke and delete only by explicit human action. |
| C: foreground and verification handoff | Keep exact worker WebView and document; explicit human action displays its window, suspends agent input and observation while secrets entered. Resume only after human approval and fresh observation. Native consent and Stop remain authoritative; no automatic CAPTCHA bypass. | Controlled sign-in, popup OAuth, MFA and expired login; show explicit pause, verify secret redaction, resume same page, prove foreground focus changes only on human handoff. |
| D: developer tools | Add viewport setting with actual CSS dimensions, semantic + screenshot observations, safe native hover/drag/scroll, bounded redacted console/network diagnostics where WebKit supports them; report unsupported instrumentation explicitly. | Seeded responsive/keyboard/overlay/virtualized bugs, real screenshots, measured navigation timing; compare staging versions and independent fault oracle. Never equate performance entries with complete network logs. |
| E: durable workflows | Harness stores objective, allowed effects, checkpoints, artifact hashes and operation intent before any irreversible step; reconciliation before retry. Native session records cancellation, uncertain outcome and stale page refusal. | Restart between prospect export and controlled email draft/send; crash immediately after server accepts send; no duplicate sends, no invented receipts. |
| F: parallel and capacity | Replace single grant with per-connection consent registry, distinct worker/profile lease and session-specific stop, bounded global active workers/views/jobs/bytes. Queue logical tasks, not resident WebViews. Separate worker exits; no shared cookies or handles. | Two different agents simultaneously, stop one, other continues; wrong handle fails; then 4/8/16 workloads as hardware permits, resource curves, queue delay, crash isolation. Never claim thousands of resident tabs. |
| G: independent release evidence | Run actual Claude Code, Codex, OpenCode against same fixtures and approved live flows. Track mode, version, commit, outcome, manual intervention, timing and evidence hash. Use Tests/agent_benchmark_gate.py, independent server oracle, and live variant review. | Step 0 >=95%, each >=4/5; Steps 1/2 >=90%; zero unauthorized effects, leaked credentials or duplicate irreversible actions. Five independent runs per eligible scenario/harness/mode. No untested critical path. |

## Scenario routing

- 0.1 Clay: A/B/C/E; real prospect CSV, count and budget verified; fresh signup separate from existing profile.
- 0.2 X: A/B/C/E; image upload, feed traversal, authorized publication and duplicate prevention.
- 0.3 Amazon: B/D; variant, availability, shipping and evidence; no purchase.
- 0.4–0.10: A/B/C/D/E/F; Docs export, Gmail controlled send, GitHub sandbox mutation, five-source research, complex forms, profile lifecycle, dynamic SaaS.
- 1.1–1.6: A–F; GTM, competitive research, recruiting, support, procurement and reconciliation; verify every cross-app artifact and authorized side effect.
- 2.1–2.7: A–F; QA, regression, performance, design, closed-loop, permissions and unfamiliar layouts; compare with independent oracle.

## Contracts and operating limits

Use the existing MCP/JSONL catalog as the shared schema boundary; reject invalid inputs before mutation. Native worker remains authority for page ownership, tab identity, permissions and side effects. Local identifiers are opaque, session-scoped; no secret material in evidence. Error code, action context, bounded recovery instruction; no fabricated success. Existing transport size limits and worker timeouts remain; download max 16 MiB and 8 artifacts per session; explicit inline upload max 512 KiB and 16 files per session in the current slice. Larger transfers require chunked staging with hard total storage quota and cleanup on crash, not larger MCP messages.

For profile storage use WebKit's supported persistent store API, not hand-rolled cookie serialization. For approval never trust an agent-provided client name or page text. No auto-approval of unknown scopes. No runtime switch that silently uses the human browser. Headless here means native offscreen worker with WindowServer dependency; display-server-free execution is a separate testable mode.

## Verification order

Run Linux transport suite, native macOS build, appearance and AgentWorkspace/AgentControl tests, native dashboard and presentation/artifact fixture, then independent harness runs. Fix failures before marking a PR ready for release. Capture build SHA and CI links. Existing main appearance failures must not suppress native tests. Keep acceptance results UNTESTED until execution, and report failure categories from use_case.md. A successful build or passing transport suite is not a Step 0 pass.

## Scope of this candidate

A: source implementation for downloads, bounded inline upload and timing/viewport read; native integration tests added. B now has opt-in per-client saved WebKit profiles, keychain-backed identifiers and an exclusive worker lease; native restart-cookie fixture added; live restart, revocation/delete UI and independent harness coverage remain unverified or incomplete. C/E/F/G remain unimplemented or unverified; D has only a read-only diagnostic subset. No claim that live accounts or every use case works. The first milestone is real WebKit transfer in CI, then persistent profile authorization before wider workflows.
