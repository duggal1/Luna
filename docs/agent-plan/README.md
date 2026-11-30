# Luna agent-native execution plan

**Current priority:** [Core-first execution plan](CORE.md). The broader roadmap below is retained for later; advanced sessions and concurrent agents are deferred until the single-agent release gate passes.

Status: planning baseline, not a claim of completed capabilities. Base: c2d3bcc2b9cfcfa9320fb388d74f6e3368e39d7f. Source: [use_case.md](../../use_case.md). PRs #1–#5 are merged. Existing runtime has native navigation, semantic observation/actions, ordinary HTML table reads, offscreen PageRoom and screenshot support, one native connection, explicit modern MCP attachment and transport validation. It does not establish isolated production headless workers, safe upload/download tools, durable cross-process state or multi-agent operation. All real scenarios remain UNTESTED absent evidence.

## Invariants

- Keep WebKit, Swift/AppKit, one canonical tool contract across MCP, JSONL and CLI. Separate harness reasoning from execution. No browser replacement or extension-based detour.
- Never bypass consent, account security, site policies or authorization. No arbitrary script or filesystem escape. Existing human tabs stay isolated and untouched. No real-world write without scope.
- Default to background/headless for agents once supported; foreground is explicit. State actual mode, never call test worlds production. Worker memory is finite: queue logical tabs/jobs and cap actual WebKit views.
- Each slice has its own branch and acceptance tests. Use [atomic PR skill](https://github.com/duggal1/github-pr/blob/main/SKILL.md). No merging a failed or unchecked native capability; use draft for unverified implementation. Rebase dependent branches onto integrated base and rerun CI. One independent outcome per PR, combine inseparable pieces.

## Proposed interfaces (not existing)

```text
Harness -> MCP/JSONL adapter -> authenticated broker -> worker lease -> native WebKit page
                                     |                    |              |
                                     v                    v              v
                               profile registry       journal       artifact store
```

Session creation returns lease, profile ID, actual execution mode and limits. Every operation receives lease and page ID; observations return document generation. Artifacts are opaque scoped IDs. Writes return observed/verified/effect_unknown, never inferred success. Parallel workers coordinate through explicit task and artifact exchange.

## Atomic PR sequence

- [01 — Step 0 browser primitives and state integrity](01-browser-primitives.md) — dependencies: PRs #1–#5
- [02 — Persistent isolated profiles and session leases](02-profile-leases.md) — dependencies: 01 document identity; existing explicit MCP attachment
- [03 — Dual presentation modes and native headless worker](03-headless-worker.md) — dependencies: 02 isolated profiles; 01 document scope
- [04 — Authorized file upload/download and artifact store](04-artifact-transfer.md) — dependencies: 02 profile/session ownership; 03 worker or existing native path
- [05 — Authentication, consent and resumable human handoff](05-auth-handoff.md) — dependencies: 02,03,04
- [06 — Durable workflows and evidence-based mutation recovery](06-durable-workflows.md) — dependencies: 02,04,05
- [07 — Concurrent agent workers and resource-aware scheduler](07-parallel-workers.md) — dependencies: 02,03,06
- [08 — Developer QA diagnostics and visual evidence](08-diagnostics.md) — dependencies: 01,03,04,06
- [09 — Step 0/1/2 actual acceptance benchmark and release gate](09-benchmark-harness.md) — dependencies: 01–08; individual suites may start earlier

01 can split into reload, pointer/keyboard and popup/document generation where each is independently usable. 04–06 can split only at complete contract boundaries. The benchmark and mode gates apply to every claimed harness. Current single dashboard fixture and mock transports prove limited primitives, not Step 0 or Step 1.
