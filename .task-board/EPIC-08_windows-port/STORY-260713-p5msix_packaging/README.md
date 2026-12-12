# Phase 5 — Packaging & public release

## Description
Package the Windows build. A self-contained portable zip is the CI/nightly/diagnostic artifact;
MSIX is the primary public channel (Store-friendly). Cover DLL bundling, app icon, HiDPI manifest,
and optional audio/notifications.

## Acceptance Criteria
- Reproducible portable zip artifact produced by CI.
- MSIX package builds and installs; ready for external/Store distribution.
- Zip retained as a diagnostic/portable build.
