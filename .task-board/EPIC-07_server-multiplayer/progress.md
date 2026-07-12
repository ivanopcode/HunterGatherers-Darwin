# Progress — EPIC-07 Server Multiplayer

- Status: IN PROGRESS — implementation hardened; deployed full-match and Coolify acceptance remain open.

## 2026-07-12 audit

- Fixed the Online flow so a host can create/copy a code and every participant can edit name/color,
  become Ready, and start/leave through the same transport-agnostic lobby.
- Fixed relay sender impersonation, unknown-target sends, same-client socket collisions, required join
  validation/optional secret, room-registry removal races, and SharePlay restoration after leaving Online.
- Added relay/server/saga/config regressions. Package tests, a real local WebSocket command-propagation
  smoke test, both app builds, and the full iOS test plan are green. Apple-framework grep is clean.
- Acceptance is not complete: the live test syncs a manifest and one committed command; it is not a full
  iOS↔macOS app match. Remote CI published the previous main image, but no Coolify webhook secret is
  configured and the observed native launchd + ephemeral quick tunnel is not the required stable
  Coolify deployment. The app intentionally rejects its placeholder default URL until a real endpoint is set.
