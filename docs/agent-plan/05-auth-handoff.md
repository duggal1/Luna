# 05 — Authentication, consent and resumable human handoff

**Dependencies:** 02,03,04

**Integration:** branch from latest integrated main once dependencies land. For independent tests, use a separate branch. No merge before focused regression and native/transport CI are green.

## Implementation and acceptance

Handle authorized Google OAuth/popups, redirects, email/password, passkeys/MFA/CAPTCHA as explicit blocked/awaiting-human states, never bypass or fabricate. Reuse system Keychain and native user-driven sensitive entry; expose only credential reference and redacted progress, no password or session cookie in transcript. A user approves challenge on the same profile and document, then agent receives a scoped resume receipt. Do not auto-approve ToS, new identity or payment. Build native pause/resume state machine with expiring challenge ID and allowed origin; stop invalidates both. Test controlled identity provider, same profile cookies after restart, denied/expired handoff, popup, logout and expired session. Live Google/Clay/X only authorized test accounts and provider-permitted automation; label provider blocks separately. Rollback leaves existing human sign-in available.

## PR completion record

Record exact head SHA, build/CI results, test evidence, regressions, risk, and verified merge SHA. Missing or blocked verification remains explicit; this document is a plan, not a completed implementation.
