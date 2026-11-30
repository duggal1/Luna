# 04 — Authorized file upload/download and artifact store

**Dependencies:** 02 profile/session ownership; 03 worker or existing native path

**Integration:** branch from latest integrated main once dependencies land. For independent tests, use a separate branch. No merge before focused regression and native/transport CI are green.

## Implementation and acceptance

Implement session-scoped workspace root with artifact IDs rather than arbitrary paths. User authorizes specific input file or directory; validate opened file descriptors, symlink traversal, size and MIME before copying; file picker adapter only responds to an explicitly targeted input. Retain native refusal of unapproved file selection. Wire WKNavigationDelegate/WKDownloadDelegate for actual attachment and blob downloads, redirect handling, safe filename normalization, byte limits and completion/failure/cancel states. Stage with unique temporary names and atomic rename, compute SHA-256, byte count, sanitized provenance and content type. No file may leave its lease unless explicit artifact export grant. API upload_file(page, locator, artifact), list_downloads, wait_download, export_artifact; local parsing is allowed after download. Fixture CSV and image upload, duplicate filenames, interrupted download, path traversal, unauthorized local file, cross-session denial, restart. Assert server-received hash and downloaded bytes match ground truth. Rollback disables new transfer commands and leaves existing human behavior untouched.

## PR completion record

Record exact head SHA, build/CI results, test evidence, regressions, risk, and verified merge SHA. Missing or blocked verification remains explicit; this document is a plan, not a completed implementation.
