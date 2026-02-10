# Add Multiplayer Restoration Tests

## Description
Add automated tests (MultiplayerCore + app where needed) that simulate crash/restart restoration for host and clients, including stale/incompatible persistence invalidation.

## Scope
- Add automated tests that simulate crash/restart restoration for both clients and host.
- Prefer hostless package tests in `Modules/Multiplayer/Tests/MultiplayerCoreTests` using `InMemoryTransport` and an in-memory `MultiplayerMatchPersisting` implementation.
- Add hosted app tests only when we need to validate SwiftUI/Relux integration behavior (side-effect suppression / restore banners).

## Acceptance Criteria
- Tests cover at least: (1) client crash restore, (2) host crash restore + reclaim authority, (3) stale/incompatible persistence rejection.
- Tests assert committed commands are applied in order and no duplicates occur after restore + sync.
- `cd Modules/Multiplayer && swift test` passes.
