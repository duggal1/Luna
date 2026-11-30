# 02 — Persistent isolated profiles and session leases

**Dependencies:** 01 document identity; existing explicit MCP attachment

**Integration:** branch from latest integrated main once dependencies land. For independent tests, use a separate branch. No merge before focused regression and native/transport CI are green.

## Implementation and acceptance

Introduce ProfileID, SessionID, PageID, generation and opaque lease token. Native authority stores a lease registry; the adapter passes explicit scoped IDs without deriving authorization from a client-supplied name. Use dedicated WKWebsiteDataStore identifiers for persistent agent profiles, nonPersistent for disposable jobs, separate download roots and settings from human browser. Audit Store.swift, Profiles.swift, AgentTrust.swift, Browser/Tab constructors and all popup paths; do not reuse SEARCH_PROBE or production Search paths. Persist only metadata and opaque references, never cookie or credential values in JSON. Atomic manifest writes, schema version, file mode 0600, crash recovery and single writer lease per profile. Separate fork identity, updater and entitlements from upstream before shipping. API profile_create/list/delete (user-approved delete), session_create/attach/list/close, page list. A restarted harness must get a new lease after authorization and rebind stable page IDs; stale handles reject. Tests two profiles with distinct cookies, restart, cross-lease denials and explicit destructive confirmation. Rollback disables agent profile creation and preserves data.

## PR completion record

Record exact head SHA, build/CI results, test evidence, regressions, risk, and verified merge SHA. Missing or blocked verification remains explicit; this document is a plan, not a completed implementation.
