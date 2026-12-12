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

## 2026-07-13 engine-suite completion

- The 23 MultiplayerEngine behavior tests now run with two parameterized backends: the original direct
  in-memory transport and the production RelayTransport over relay wire frames. Both backends pass every
  lobby, command, disconnect/relaunch, loss/retry, heartbeat, resync, persistence, and authority scenario.
- The parameterization exposed one real transport gap: a valid server-stamped frame from a peer whose
  `peerJoined` event was missed was discarded. RelayTransport now treats the stamped frame as membership
  evidence while still requiring its embedded sender to match; a focused regression covers the recovery.
- Re-verified against the currently deployed hardened server through the public quick-tunnel WSS:
  `/health` is 200 and both real-WebSocket smoke tests pass. Full iOS test plan and macOS build remain green.
- Acceptance now remaining: a full match using real iOS + macOS app instances, and the required
  CI→GHCR→Coolify deployment behind a stable `wss://tundra-mp.<domain>/ws` endpoint.
- Deployment audit correction: Coolify is installed and healthy on the `relux` host (Colima profile,
  Traefik proxy, API available locally), but it has no Tundra relay application. The current relay is still
  the separate launchd service behind an ephemeral quick tunnel, and GitHub has no Coolify deploy secret.
