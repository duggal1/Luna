# 01 — Step 0 browser primitives and state integrity

**Dependencies:** PRs #1–#5

**Integration:** branch from latest integrated main once dependencies land. For independent tests, use a separate branch. No merge before focused regression and native/transport CI are green.

## Implementation and acceptance

Add reload, explicit tab activation/presentation, window/popup and document identity; then separate input interactions (hover, pointer click, drag, selection, safe page-scoped keyboard commands) into coherent independently testable slices. Extend existing AgentControl/PageScripts and the shared bridge rather than duplicating WebKit. Use an operation-scoped document generation and validate handles against owner, page and document; never expose arbitrary JS in a signed-in page. Keep existing native consent, secret redaction and private tab boundaries. 

First implement reload as a standalone safe slice: agent-owned tab only, invalidate snapshots before navigation, return settled outcome and optional outline; no silent retry of a form POST; test stale old handles and an actual fixture counter on reload. Next add semantic pointer and input with hit-testing and action receipts; explicit keyboard allowlist and page-local clipboard only. Popup handles inherit owner only when native opener is verified. Fixture: dynamic SPA, popup, form, modal and virtual list. Verify layout variants and fresh observation after navigation. No new feature advertised unless native and transport tests pass. Rollback per primitive; old tools remain compatible.

## PR completion record

Record exact head SHA, build/CI results, test evidence, regressions, risk, and verified merge SHA. Missing or blocked verification remains explicit; this document is a plan, not a completed implementation.
