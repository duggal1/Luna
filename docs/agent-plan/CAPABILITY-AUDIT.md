# Luna capability audit — 2026-12-04

Source: [acceptance specification](../../use_case.md). This is a static source review of candidate `d2a67063a42671d156eca9ae32598df652306aae`, not live execution evidence.

| Gate | Current source-level finding | Acceptance status |
|---|---|---|
| Step 0 | MCP, CLI and JSONL transports; native navigation, semantic observation/actions, table reads, offscreen PageRoom and screenshots. | UNTESTED — no full live workflow or repeated independent fixture records. |
| Step 1 | Individual page operations and workflow helper exist; durable cross-application execution, isolated persistent leases, secure artifact transfer and side-effect reconciliation not established. | UNTESTED |
| Step 2 | Some native observation and screenshot primitives. Complete QA, diagnostics, preview comparison and closed-loop verification not established. | UNTESTED |
| Offscreen | Native PageRoom, presentation inspection and a targeted fixture test exist. | UNTESTED against full spec |
| Headless | No evidence of a production independent worker; offscreen is not display-server-free headless. | UNTESTED |
| Parallel agents | Native AgentControl explicitly allows one connection at a time. | BLOCKED_CAPABILITY (source-level limitation; no parallel run performed) |
| Load | No measured thousands-job queue, worker memory budget or resource curves. | UNTESTED |

The benchmark validator now defaults to all three steps and all three modes for Claude Code, Codex and OpenCode. Missing records explicitly remain UNTESTED and fail the fixture gate. Structural validation and unit tests are not independent browser task execution. Live authorization, artifact integrity and concurrency evidence remain distinct.

Release ordering: establish native isolated profile leases, production offscreen workers, scoped file transfer and authentication handoffs; add durable workflow checkpoints and effect verification; then concurrent workers, diagnostics and independently verified scenario runs. Do not mark a level complete from build or transport tests.

## Brand migration boundaries

Root signing resource filenames, AppleScript dictionary, MCP launcher, source/test directories, engine source and bench skill now use Luna. Generic version, build and bench tools are retained. Historical Swift module names, executable/output filenames, entitlements' provisioned application identifiers, CloudKit and storage keys remain deliberately stable until a coordinated release/signing and data migration is verified. Functional search terminology is not old branding. Existing clients pointing to the old MCP launcher must use `luna mcp` or `luna-mcp`.

## Follow-up candidate: verified browser artifacts

Source audit of main `b108c9b5be20a85b191e12feedc6a2c0d86c6bc9`: the separate offscreen worker exists but uses a nonpersistent data store; uploads are explicitly denied; downloads were explicitly cancelled. This candidate adds actual WebKit download capture, scoped session IDs, bounded file size/count, integrity-checked export to a private local path, and stronger failure stopping in the workflow driver. Source-level implementation and fixtures are not acceptance evidence. Step 0–2 remain UNTESTED. Persistent identity, authorized verification handoff, uploads, independent concurrent agents, and full diagnostics remain release blockers. The downloaded artifact is untrusted content and is never automatically executed.
