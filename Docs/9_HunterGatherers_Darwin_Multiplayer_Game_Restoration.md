# Multiplayer Game Restoration (SharePlay-First)

**Project:** Tundra Clans (HunterGatherers-Darwin)  
**Scope:** Multiplayer match restoration across app restarts/crashes (host + clients)  
**Status:** Draft (Implementation Research)  
**Last updated:** 2026-02-10  

This document is a deep-dive into **how to restore an in-progress multiplayer match** when:

- the app is force-quit or crashes mid-match,
- the device transitions networks (Wi-Fi <-> cellular) and the SharePlay session enters transient states,
- a participant disconnects/reconnects (possibly with a new ephemeral `PeerID`),
- local state diverges and a resync is required.

The guiding principle remains the same as the existing resilience design:

> **Never play in the void.** When we are not confident all peers share the same authoritative match state, we pause and disable inputs until we regain confidence.

This doc focuses on **restoration** (disk + reconnect), building on the existing multiplayer architecture and recovery layers:

- `Docs/7_HunterGatherers_Darwin_Multiplayer_Architecture_RFC.md`
- `Docs/8_HunterGatherers_Darwin_Multiplayer_Resilience_And_Recovery.md`

---

## 1) Definitions (What “Restoration” Means Here)

### 1.1 Restoration vs Resync vs Replay

- **Restoration (disk restore):** Rebuild local game-loop state after app restart by replaying a persisted, authoritative prefix of the match’s committed command log.
- **Resync (network sync):** Catch up to the host by requesting missing committed commands (`syncRequest` / `syncResponse`) and applying them in order.
- **Full resync:** Restart local match state from the manifest and request the committed log from sequence 1 (used after desync detection).
- **Replay (local):** Deterministically re-emit already-committed commands from sequence 1 into the local game loop (host-only utility used today for manual recovery).

### 1.2 Identities

- `PeerID`: ephemeral transport identity (SharePlay participant ID). Must not be used for seat ownership.
- `ClientID`: stable app-level identity (persisted by the app, e.g. Keychain). Used for seat ownership and reconnect mapping.
- `Seat`: game-level slot; v1 uses `PlayerColor` as the seat.

### 1.3 Authoritative State

The authoritative match is:

- `SessionManifest` (rules + decks + seat assignment)
- plus an **ordered committed command log** (`CommittedCommand` by `seq`)

Everything else (board, topology, scores, UI highlights) is **derived** and must be rebuilt by replaying committed commands through the normal game loop pipeline.

---

## 2) Current Implementation (What Exists Today)

### 2.1 Multiplayer protocol supports event-sourced reconstruction

Key types (Codable / wire-safe):

- `Modules/Multiplayer/Sources/API/SessionManifest.swift`
- `Modules/Multiplayer/Sources/API/GameCommand.swift`
- `Modules/Multiplayer/Sources/API/MultiplayerEnvelope.swift` (`CommittedCommand`, `SyncResponsePayload`, `PingPayload`, etc)

Core idea: replicate only stable **intent** (`GameCommand`), not Relux internals.

### 2.2 Engine already persists match state (optional store)

`Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift` includes:

- optional `matchStore: MultiplayerMatchPersisting`
- persistence model: `Modules/Multiplayer/Sources/Core/MultiplayerMatchPersistence.swift`
  - `MultiplayerMatchPersistedState { manifest, committed, lastAppliedSeq, lastCommittedSeq }`
- write points: `persistCurrentMatchState()` after manifest/sync/commit processing
- read point: `seedFromPersistenceIfAvailable(sessionID:)` when manifest/sync arrives

Important nuance:

- engine’s `lastAppliedSeq` means “applied in engine order” (ready-to-apply emitted), not a strict acknowledgement from the game loop.
- by seeding `lastAppliedSeq` from persistence before applying a new sync response, the engine can avoid re-emitting a large prefix during recovery.

### 2.3 App has a concrete match store implementation

`HunterGatherers-iOS/App/Persistence/MultiplayerMatchStore.swift`:

- stores one match state blob in `UserDefaults` (`com.tundraclans.huntergatherers.multiplayer.match`)
- can `load(sessionID:)`, `save`, and `clear(sessionID:)`

### 2.4 App already replays persisted commands into the game loop (client path)

`HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`:

- on match start (`maybeStartGame`) it calls `restorePersistedMatchIfAvailable(sessionID:)`
  - loads persisted state for that `sessionID`
  - replays the committed prefix up to `maxSeq = min(lastAppliedSeq, lastCommittedSeq)`
  - applies commands as `GameEffect.*` so the normal saga loop rebuilds derived state
- on full-resync (`handleNeedsFullResync`) it also uses the persisted prefix as a “checkpoint”
  - then calls `engine.beginFullResyncFromStart()`; when sync response arrives, engine seeds its `lastAppliedSeq` and won’t re-emit the already-restored prefix

This means: **client-side restoration is partially implemented already**, but is still missing some key robustness/UX pieces (below).

---

## 3) What’s Missing (Gaps For “Real Restoration”)

### 3.1 Host restoration after app restart is not implemented

If the match host’s app restarts mid-match, today:

- the SharePlay transport can reconnect to the same `GroupSession`,
- but the engine restarts in `.client` role and does not automatically reclaim host authority,
- other peers can remain indefinitely paused because heartbeats stop (host is the only sender during a match),
- the host cannot broadcast a new manifest/sync snapshot unless it becomes host again.

We need an explicit **host resume** flow driven by persistence.

### 3.2 Initial host manifest persistence is not guaranteed

`MultiplayerEngine.commit(...)` persists on every committed command, but:

- `becomeHost(manifest:)` does not persist the new manifest immediately
- if the host crashes before the first move, the persisted match record may be stale (previous match) or empty

We need to persist the manifest + empty log at match start.

### 3.3 Restoration should be “silent” (no side effects)

Restoration/replay is effectively a deterministic rebuild and should suppress:

- turn haptics/sounds,
- transient toasts/banners,
- camera auto-follow / auto-zoom,
- “error-like” placement messages that are artifacts of replay timing.

This is related to existing `EPIC-05 > STORY-03 > TASK-18` (resync replay suppression), but restoration on app restart needs to be included.

### 3.4 Persistence durability (host crash window)

Today, host commit flow is:

1. append to `committedBySeq`
2. broadcast `commandCommitted`
3. `applyCommittedInOrder()` (advance `lastAppliedSeq`, emit events)
4. `persistCurrentMatchState()`

If the host process crashes after (2) but before (4), peers may have a committed command that the host did not durably record.

This is the worst-case scenario for host-authoritative replication: after restart, the host can come back with a shorter log than clients.

Mitigations:

- **write-ahead persistence**: persist the new committed entry before broadcasting it, or
- **host pull recovery** (optional): allow host to request missing committed entries from peers when it detects peers are ahead (more complex; basically “repair the host”).

### 3.5 UX: “Resume match” vs “Start new match”

Users need a clear, deterministic UX when:

- SharePlay session is active and a match is already in progress,
- the device has a persisted match record but the transport is not currently in a session,
- the persisted record is stale/incompatible.

---

## 4) Proposed Restoration Model (Robust, Minimal, Deterministic)

### 4.1 Always restore from manifest + committed log

We do not persist derived game state (board/topology). We persist:

- `SessionManifest` (canonical match config)
- committed command log entries (`CommittedCommand`)
- `lastAppliedSeq` and `lastCommittedSeq` (for checkpointing)

Then restore by replaying committed commands as `GameEffect`s through the normal `GameLoopSaga` pipeline.

This matches existing architecture and avoids making `TopologySnapshot` / `BoardSnapshot` Codable.

### 4.2 Restoration has two phases (disk then network)

1. **Disk restore (fast local rebuild)**
   - start the match UI/game loop from the persisted manifest
   - apply the persisted committed prefix (safe prefix: `1...maxSeq`)
   - disable input (match considered paused) while restoration is underway

2. **Network reconciliation (authoritative host)**
   - once connected to the SharePlay session, request incremental sync from `maxSeq + 1`
   - host validates base sequence, peers apply strictly by `seq`
   - host heartbeats + log digest detect divergence; full resync if needed

### 4.3 Client restoration flow (cold start / crash restart)

Target behavior:

- If a match is active in the SharePlay session and a persisted match exists for that `sessionID`, the client restores quickly and then syncs any missing tail.
- If no match is active, persisted multiplayer match state is treated as stale and should be discarded (with a user-visible reason where possible).

Concrete steps (ideal v1):

1. App launches and starts SharePlay listening (`MultiplayerEffect.startSharePlayListening`).
2. Engine connects to transport and begins receiving out-of-band `ping`/`hello`.
3. When engine receives `manifest` or `syncResponse`:
   - saga builds `GameSetup` from manifest (`MultiplayerGameSetupBuilder.makeSetup`)
   - saga starts game loop (`GameEffect.startGame(setup)`)
   - saga replays persisted prefix `<= maxSeq` into the game loop
   - engine requests sync from `maxSeq + 1` (already does `lastAppliedSeq + 1`, where `lastAppliedSeq` is seeded from persistence)
4. During the rebuild and until sync catches up, UI input stays disabled (paused) and side effects are suppressed.

This is close to current behavior, but requires explicit “silent restore” UX and better stale-save handling.

### 4.4 Host restoration flow (host crash + restart)

Target behavior:

- Host can rejoin the SharePlay session and **reclaim host authority** for the in-progress match using the persisted manifest/log.
- Host immediately broadcasts a full sync snapshot so any peers converge, then resumes heartbeats and normal turn flow.

Concrete steps (proposed):

1. App launches; SharePlay transport reconnects to the existing session (if still active).
2. If there is a persisted match whose `manifest.hostClientID == localClientID`:
   - start local game loop from manifest and replay the persisted committed prefix
   - instruct engine to **resume as host** from persisted state:
     - set role = host, manifest = persisted.manifest
     - set committed log + `lastCommittedSeq` + `lastAppliedSeq` based on persisted state
     - start heartbeat loop (host now sends `ping`)
     - broadcast `syncResponse(manifest, committed)` to all peers (best-effort)
3. Peers that were paused due to stale host heartbeat resume once host heartbeats return.

Notes:

- This is not “host migration”. The authority remains the same `hostClientID`.
- We should not require being the elected lobby host by `PeerID` ordering to resume a match; `hostClientID` is the authority for matches.

### 4.5 How to detect stale or incompatible persisted state

The persisted record must be rejected/cleared when:

- `MultiplayerProtocolVersion.current` changed (wire format incompatible)
- `manifest.tileDatabase.sha256` does not match local DB (builder already checks)
- `manifest.rulesVersion` is incompatible (policy decision; at minimum reject major version mismatches)
- the SharePlay session is not active and we have no way to reach the host (stale record)
- decode fails (corruption)

For UX: treat these as “cannot restore” with a clear reason and an option to discard.

---

## 5) Edge Cases (Exhaustive Checklist)

This section is the “don’t get surprised later” list. Any robust restoration implementation should explicitly account for these.

### 5.1 Transport / SharePlay quirks

- SharePlay can miss/delay `.peerJoined`/`.peerLeft` events.
- SharePlay can enter `.waiting` transiently during network transitions (transport emits `.connecting`).
- `PeerID` can change across reconnects; mapping must converge via `hello`/`ping`/`pong`.
- Envelopes can arrive after long delay (“stragglers”) from a previous match session ID.
- Session can be invalidated while app is backgrounded; on resume we must treat it as terminal.

Restoration implications:

- Do not assume transport events are authoritative; rely on heartbeat + out-of-band identity.
- Always scope persisted restoration to `SessionManifest.sessionID` once known.

### 5.2 Lifecycle / crash timing windows

- Client crashes:
  - after proposing a command but before commit/reject arrives
  - after receiving a commit but before game loop applies it
  - during a full resync replay
- Host crashes:
  - after committing/broadcasting a command but before it is durably persisted
  - immediately after starting the match (manifest not persisted yet)
- App is killed while backgrounded (common on iOS under memory pressure).
- Device rotates / scene changes during restore; SwiftUI re-renders repeatedly.

Restoration implications:

- Persistent store must be updated frequently enough to make disk restore meaningful.
- Restore/replay must be idempotent and side-effect suppressed.

### 5.3 Persisted data integrity

- Corrupted JSON (partial write, truncated bytes).
- `lastAppliedSeq > lastCommittedSeq` (should clamp to safe prefix).
- `committed` list contains duplicates, or missing sequences (gaps).
- Commands reference `featureID`/`occupantIndex` that no longer match if engine rules changed.
- Multiple matches in rapid succession (old record not cleared).

Restoration implications:

- Validate the persisted record before using it:
  - ensure committed entries are unique by `seq`
  - compute safe `maxSeq` as the largest contiguous prefix from 1 without gaps, and also clamp to `min(lastAppliedSeq, lastCommittedSeq)`
  - if prefix is empty but manifest exists, we can still restore “start-of-match” state
- If validation fails, discard with reason.

### 5.4 Compatibility / versioning

- `protocolVersion` mismatch: ignore envelopes + discard persisted record for that session.
- tile database mismatch (hash mismatch): restoration must fail fast with clear message.
- rules version mismatch: decide policy (at minimum reject incompatible major changes).

Restoration implications:

- Compatibility checks should happen as early as possible (engine or saga) so we don’t start a broken restore.

### 5.5 Game semantics / determinism hazards

Commands include references that assume deterministic replay:

- `featureID` (topology-assigned IDs)
- `connectionID` (tile connection IDs from JSON spec)
- `occupantIndex` (order-dependent)

Determinism hazards:

- Any change in topology feature ID assignment rules can break replay of stored `featureID` references.
- Any change to occupant ordering can break `occupantIndex` references.
- Any non-deterministic iteration order in topology integration would break replay consistency.

Restoration implications:

- Treat protocol bumps as mandatory when any of these semantics change.
- Add regression tests that replay a saved command log and assert:
  - the same `featureID` anchors exist at the expected time
  - occupant indices remain stable through merges/clears

### 5.6 Mid-turn states (the “hard” restores)

Unlike pure “commitTurn” logs, we support commands during meeple action phase:

- `.placeTile(...)` (committed tile placement step)
- `.rotateCommittedTile(...)`
- `.undoCommittedTilePlacement(...)`
- `.placeMeeple(...)` / `.placeHut(...)` / `.passMeepleAction`
- `.returnMeeple(...)`
- `.commitTurn(...)` (atomic shortcut)

Restoration must correctly rebuild:

- whether there is a committed tile awaiting meeple action,
- whether it was rotated/undone,
- correct `GamePhase` and `currentTile` / draft rotation,
- correct `MeeplePlacementOptions` and highlights.

Restoration implications:

- prefer replaying through the exact same `GameEffect` pipeline that produced these states originally.
- ensure side effects are suppressed during replay (resync and disk restore).

### 5.7 Concurrency / ordering in app integration

- Engine can emit `.readyToApply` before the game loop has started (saga buffers today).
- Persisted restore might apply commands while buffered network commands exist.
- Commands must be applied strictly in order; no interleaving (especially during restore).

Restoration implications:

- during restore, pause or buffer any incoming committed commands until:
  - `GameEffect.startGame` has executed, and
  - the persisted prefix has been applied.

### 5.8 Host durability and “host behind client” scenario

Worst-case:

- host broadcasted `commandCommitted(seq: N)` successfully,
- host crashed before persisting,
- a client persisted and will later report `lastAppliedSeq >= N`,
- host restarts from disk missing `N`.

Restoration implications:

- v1 mitigation: **write-ahead persistence** on host commits.
- optional later: “host repair” mode (host can request missing entries from peers only during restoration, with strict validation).

---

## 6) Proposed Implementation Plan (Epics -> Stories -> Tasks)

The task-board already organizes work by bounded context epics (`EPIC-05 multiplayer`, `EPIC-03 app-ui`). This plan maps restoration work into those epics.

### 6.1 EPIC-05 (Multiplayer): Core restoration primitives

Stories and tasks to implement in `Modules/Multiplayer` + `HunterGatherers-iOS/App/Multiplayer`:

1. **Host resume from persistence**
   - Add ability to load the latest persisted match state (not only by known sessionID).
   - Add a host-only resume API in `MultiplayerEngine` that:
     - sets role/manifest/committed log,
     - restores `lastCommittedSeq`/`lastAppliedSeq`,
     - broadcasts full sync snapshot,
     - resumes heartbeat loop.

2. **Persist on match start**
   - Ensure host persists `manifest + empty log` immediately on `becomeHost(manifest:)`.

3. **Durable host commit (write-ahead log)**
   - Persist the newly committed entry before broadcasting it.
   - Add validation so persisted state can be safely replayed even if the app is killed at any instruction boundary.

4. **Restore/replay suppression hooks**
   - Define an explicit “restoring” pause state (either reuse `.resyncing` or add a new pause reason).
   - Use that to drive UI suppression consistently.

5. **Test harness**
   - Add `MultiplayerCoreTests` that simulate:
     - client crash/restart mid-match restore
     - host crash/restart and reclaim authority
     - host crash window around commit persistence vs broadcast

### 6.2 EPIC-03 (App UI): Restoration UX + Saved Games integration

Stories and tasks in `HunterGatherers-iOS/App/UI`:

1. **Restoration UX**
   - When restoring/resyncing, show a clear banner/overlay: “Restoring match…” / “Syncing…”
   - Inputs disabled; no side effects; optimistic overlays cleared.

2. **Resume/discard affordances**
   - Add an explicit “Discard multiplayer restore data” action for stuck/stale saves.
   - Optionally integrate into the existing Saved Games screen (currently hot-seat only).

3. **Error UX**
   - Tile DB mismatch / rules mismatch should show a specific error and a safe fallback action:
     - return to lobby/setup
     - discard persisted record

---

## 7) Recommended Acceptance Tests (High Signal)

These tests should be used to validate restoration is truly robust:

1. **Client restore after crash**
   - Start match, apply N commands, persist.
   - Recreate the client engine + saga, reconnect, restore from disk, then receive sync tail.
   - Assert final board/topology/score state matches the pre-crash state.

2. **Host restore after crash**
   - Start match as host, commit several commands, persist.
   - Recreate the host engine + saga, reconnect, resume host, broadcast full sync.
   - Assert clients converge and the match unpauses once host heartbeats return.

3. **Host crash during commit window**
   - Simulate: broadcast commit, kill host before persistence.
   - Validate the system pauses safely and either:
     - write-ahead persistence prevents this state, or
     - host repair logic (if implemented) reconciles.

4. **Compatibility rejection**
   - Tamper tile DB hash in manifest and ensure restore fails with a specific user-facing error and no partial state.

