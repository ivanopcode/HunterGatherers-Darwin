# Progress — Hummingbird relay server

- Status: IMPLEMENTED LOCALLY — standalone changes are not published/deployed.
- The Hummingbird server remains game-agnostic and opaque. It now rejects missing/oversized room/client
  parameters, supports optional `ROOM_SECRET`, assigns connection-scoped peer IDs, refuses routing from
  non-members, deduplicates targets, and keeps room acquisition/removal atomic with active socket leases.
- Five server unit tests and two real local-WebSocket smoke tests pass; `/health` returns 200.
- Next: commit/push the standalone repo, let its Docker build run on Linux CI, then deploy that exact digest.
