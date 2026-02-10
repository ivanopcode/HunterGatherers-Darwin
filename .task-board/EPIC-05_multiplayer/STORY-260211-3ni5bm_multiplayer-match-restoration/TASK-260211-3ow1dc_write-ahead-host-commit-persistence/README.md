# Write-Ahead Persist For Host Commits

## Description
Harden host durability by persisting committed commands before broadcasting them (reduce host-crash window where clients have commits the host did not persist).

## Scope
- Reorder host commit flow so persistence happens before broadcasting the committed command (reduce the host-crash durability window).
- Validate persistence is atomic enough for our needs (UserDefaults vs file-based atomic write); document tradeoffs.
- Primary code: `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`, `HunterGatherers-iOS/App/Persistence/MultiplayerMatchStore.swift`.

## Acceptance Criteria
- Host persists the newly committed entry (and updated sequence counters) before broadcasting `commandCommitted`.
- If a host crash occurs after broadcast, the persisted log still contains the committed entry on restart.
- If a crash occurs after persistence but before broadcast, peers can recover via sync request and receive the persisted entry.
- Add a regression test that simulates the ordering (in-memory store + transport) and asserts the persisted state is always a superset of what has been broadcast.
