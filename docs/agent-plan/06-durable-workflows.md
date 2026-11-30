# 06 — Durable workflows and evidence-based mutation recovery

**Dependencies:** 02,04,05

**Integration:** branch from latest integrated main once dependencies land. For independent tests, use a separate branch. No merge before focused regression and native/transport CI are green.

## Implementation and acceptance

Implement run ledger (SQLite WAL or equivalent transactional store, one writer per run), idempotency scope, operation ID, intent, pending/observed/verified/effect_unknown, timestamps, artifact references, checkpoints and cancellation. No automatic replay of irreversible writes; inspect site state and require explicit resolution when verification is unavailable. Separate execution receipt from website business outcome. Atomic checkpoint before external write; after disconnect, new lease resumes from verified checkpoint, not stale element IDs. Redact traces and cap storage. Add read-only evidence export and bounded recovery. Test controlled send/submit/charge fixtures with lost reply before and after commit; zero duplicate effects, restart mid-run, stop during wait, stale lease. Keep ordinary legacy run available; no claim of exactly-once execution on arbitrary websites.

## PR completion record

Record exact head SHA, build/CI results, test evidence, regressions, risk, and verified merge SHA. Missing or blocked verification remains explicit; this document is a plan, not a completed implementation.
