# 09 — Step 0/1/2 actual acceptance benchmark and release gate

**Dependencies:** 01–08; individual suites may start earlier

**Integration:** branch from latest integrated main once dependencies land. For independent tests, use a separate branch. No merge before focused regression and native/transport CI are green.

## Implementation and acceptance

Run deterministic fixture tests plus genuine authorized live integration runs for each harness (Claude Code, Codex, OpenCode), not scripted API substitutions. Test run manifest schema: scenario, variant, mode, commit, harness/model, OS, profile, authorization, timestamps, result, evidence hashes and verification oracle. Keep fixture driver separate from actual agent task, use changed layout and seeded data to prevent hardcoded scripts. Step 0: 0.1 Clay onboarding/export, 0.2 X profile/feed, 0.3 Amazon comparison, 0.4 Drive/Docs/Sheets, 0.5 Gmail, 0.6 GitHub, 0.7 multi-source research, 0.8 complex forms/file transfer, 0.9 lifecycle, 0.10 dynamic SaaS. Step 1: GTM 1.1 plus competitor intelligence, recruiting, support, procurement, reconciliation. Step 2: QA, preview comparisons, performance, UI/UX, closed-loop fix, role isolation, unfamiliar UI. Start every scenario UNTESTED, maintain exact evidence status. Five independent runs per scenario/harness where feasible, targets 95% Step 0 aggregate and 4/5 each, 90% Steps 1 and 2, zero unauthorized actions, leaks, duplicate side effects or manual rescue in passes. External blocks are disclosed separately, no fake pass. Run mode and concurrency suite from use_case.md §11. Release only when mandatory gates meet criteria and all failures tracked. CI artifact includes redacted reports; authorized live suites are separately opted in, never run on untrusted PR credentials. Rollback prevents unsupported marketing claims, not suppresses failed results.

## PR completion record

Record exact head SHA, build/CI results, test evidence, regressions, risk, and verified merge SHA. Missing or blocked verification remains explicit; this document is a plan, not a completed implementation.
