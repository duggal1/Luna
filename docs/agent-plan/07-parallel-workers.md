# 07 — Concurrent agent workers and resource-aware scheduler

**Dependencies:** 02,03,06

**Integration:** branch from latest integrated main once dependencies land. For independent tests, use a separate branch. No merge before focused regression and native/transport CI are green.

## Implementation and acceptance

Replace singleton native connection model for agent-owned workers with a broker actor mapping worker/lease/profile/page ownership. One serialized command lane per page or conflicting profile operation; independent workers run concurrently, WebKit stays main actor per process. Per-worker authenticated IPC, process lifecycle and crash isolation; disallow cross-lease access by native checks. Configurable active pages/workers, bounded queue, weighted fairness, cancellation, idle eviction, memory pressure handling and resource telemetry. Start conservative; no claim thousands of live WKWebViews. Admit thousands of logical tasks only with bounded storage; keep at most measured safe number resident. Explicit coordination uses immutable artifact IDs and a task mailbox, not shared cookies or implicit ownership. Two agents with separate test accounts start simultaneously, navigate/filter/export distinct data, stop/crash one and prove other unaffected. Stress 2/4/8 workers, 1000+ queued tasks, record RSS, p95 queue wait, throughput, failures, foreground responsiveness and no focus changes. Test M1 8 GB as a target, not assumed capacity. Rollback lower caps/disable new broker path.

## PR completion record

Record exact head SHA, build/CI results, test evidence, regressions, risk, and verified merge SHA. Missing or blocked verification remains explicit; this document is a plan, not a completed implementation.
