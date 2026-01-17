# Multiplayer Resilience & Recovery (Layered Protections)

**Project:** Tundra Clans (HunterGatherers-Darwin)  
**Scope:** SharePlay-first multiplayer correctness and recovery under unstable networks  
**Last updated:** 2026-01-17  

This document explains **every layer of protection** used to keep multiplayer matches correct and playable when:

- the local network briefly drops,
- Wi‑Fi ↔ cellular changes occur,
- SharePlay participant events are delayed/missed,
- packets arrive out of order (rare), or
- local state diverges from the host (desync).

The guiding principle is **never play in the void**: when we are not confident that all peers share the same authoritative
match state, we pause and disable inputs until we regain confidence.

---

## 0) Mental model

There are three “planes” that interact:

1. **Transport plane** (SharePlay / future transports): delivers envelopes and emits connect/disconnect events.
2. **Multiplayer engine plane** (`MultiplayerEngine`): host-authoritative sequencing + sync + pause decisions.
3. **App plane** (Relux + SwiftUI): input gating, optimistic UI safety, and *local network monitoring*.

**Core game logic does not know about networking.** The game loop still executes `GameEffect`s; multiplayer only replicates
`GameCommand`s and routes committed commands back into the game loop.

---

## 1) Key types and where they live

### Wire protocol (`Modules/Multiplayer/Sources/API`)

- `MultiplayerEnvelope`: versioned wrapper around all messages.
- `MultiplayerPayload`: payload enum.
- `PingPayload` / `PongPayload`: host heartbeat.
- `ClientStatusPayload`: explicit “I’m unstable / I’m stable” signal.
- `SessionManifest`: match configuration (session ID, players, deck order, etc).

### Engine (`Modules/Multiplayer/Sources/Core`)

- `MultiplayerEngine` (actor): owns session logic and emits `MultiplayerEngineEvent`s (snapshots, commits, resync).
- `MultiplayerSnapshot`: UI-friendly snapshot of current multiplayer state.
- `MultiplayerPauseReason`: why inputs must be disabled.

### App integration (`HunterGatherers-iOS/App`)

- `MultiplayerSaga`: bridges `MultiplayerEngine` events into Relux state and the game loop; also observes local network status.
- `MultiplayerState`: stores the latest `MultiplayerSnapshot` for UI.
- `UI.GameBoard.Container`: gates input + shows pause banners.
- `ConnectionMonitorModule`: wires `relux-connectionmonitor` into Relux and IoC.
- `ConnectionMonitorNetworkConnectionMonitor`: adapter that converts `ConnectionMonitor.State` to a multiplayer-friendly stream.

---

## 2) Layered protections (from outermost UX to deepest correctness)

### Layer 1 — UI input gating (“never play in the void”)

**Where:** `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`  

Inputs are allowed only if all of these are true:

- no multiplayer match is active **OR**
- (multiplayer match is active) transport is connected AND match state is running AND it’s the local player’s turn.

This ensures the UI never allows local actions when the engine believes the match is paused or connectivity is uncertain.

### Layer 2 — Optimistic UI is strictly visual and self-healing

**Where:** `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`, `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`  

We allow a *visual* optimistic tile placement overlay for responsiveness, but:

- It is never applied to the game loop locally.
- It is correlated by `commandID`.
- It is cleared only when the authoritative commit/reject arrives.
- It is also cleared aggressively whenever we enter a paused/degraded state (disconnect, pause, resync, network instability).

This prevents “stuck move” UX after reconnects.

### Layer 3 — Local network monitoring (NWPathMonitor via Relux module)

**Where:** `HunterGatherers-iOS/App/ConnectionMonitor/ConnectionMonitorModule.swift`,
`HunterGatherers-iOS/App/→EntryPoint/→HunterGatherers+App.swift`  

At app startup we start a `ConnectionMonitor` saga that watches `NWPathMonitor` and updates `ConnectionMonitor.State.status`
(connected/expensive).

This is **local-only** telemetry: it does not “prove” other peers are reachable, but it gives an early signal that the device
is in a network transition (Wi‑Fi/cellular change, brief drop, etc.).

### Layer 4 — Stabilization debounce (“unstable now, stable after N seconds”)

**Where:** `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`  

Rule of thumb:

- Any **change** in network status triggers **local unstable** immediately (even if still connected).
- We report **stable** only after the status has remained unchanged and connected for a debounce window.

Default debounce: **2.0 seconds**.

Why:

- Many real-world transitions flap quickly (e.g. Wi‑Fi → cellular, captive portal, VPN reconnect).
- The safest policy for a turn-based deterministic game is to briefly pause and then resume once stable.

### Layer 5 — Explicit “I’m unstable” protocol (`clientStatus`)

**Where:** `Modules/Multiplayer/Sources/API/MultiplayerEnvelope.swift`,
`Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`  

When local stability changes, the app dispatches:

- `MultiplayerEffect.localNetworkStabilityChanged(isStable:reason:)`

Which triggers the engine to:

- update local status immediately, and
- best-effort send `MultiplayerPayload.clientStatus(ClientStatusPayload)` to the host (or broadcast if needed).

`ClientStatusPayload` fields:

- `clientID`: stable identity.
- `seq`: monotonically increasing sequence number (per-client stream).
- `isStable`: boolean.
- `reason`: optional diagnostics (non-gameplay).
- `activeMatchSessionID`: scoping (ignored if it doesn’t match the active match).

**Out-of-band processing:** `clientStatus` is handled like `hello`/`ping`/`pong` even if session IDs differ. This prevents
lost lifecycle events from trapping peers.

**Anti-stale rule:** the host ignores status updates with `seq <= lastSeenSeq` for that `clientID`.

### Layer 6 — Host heartbeat (`ping`/`pong`) and disconnect pause

**Where:** `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`  

The host (and lobby host) periodically broadcasts `ping`:

- interval: **1.5s**
- timeout for “stale”: **5.0s**
- initial grace window (avoid instant pause at start/reconnect): **3.0s**

Clients respond with `pong`.

**Host-side pause condition (disconnect):**

- if any seated player hasn’t produced recent `pong`s (or a transport-level peer-left happens), the host pauses.

This pause reason is propagated via `ping` so all clients disable input consistently.

### Layer 7 — Host pause propagation (authoritative pause signal)

**Where:** `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`  

The host determines a single “pause signal” for the match and includes it in `ping`:

- `pausedClientID`: used for hard disconnects.
- `pausedForNetworkUnstableClientID`: used when a seated client reports unstable via `clientStatus`.

Clients:

- pause if host heartbeat goes stale (silent host disconnect), or
- pause if host reports a pause signal in `ping`.

This makes the host the single authority for whether the match is playable.

### Layer 8 — “Base sequence” proposal validation (“never commit from a stale client”)

**Where:** `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`  

When a client proposes a move, it includes `baseSeq` (its last applied committed sequence).

Host rejects proposals when:

- `baseSeq != host.lastAppliedSeq`

This prevents a client that is behind (e.g. during reconnect churn) from submitting a move based on an outdated board.

### Layer 9 — Gap detection + incremental sync (`syncRequest` / `syncResponse`)

**Where:** `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`  

Clients apply committed commands strictly by `seq`.

If the client detects it is behind:

- it requests `syncRequest(fromSeq: lastAppliedSeq + 1)`
- host responds with `syncResponse(manifest, committed[fromSeq...])`

This is the “fast path” recovery that does not restart the match.

### Layer 10 — Desync detection (command log digest) + full resync

**Where:** `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`,
`HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`  

Host includes `appliedCommandsHash` in `ping` for the current `lastAppliedSeq`.

Client compares:

- `host.appliedCommandsHash(seq: X)` vs `local.appliedCommandsHash(seq: X)`

If mismatch:

- client emits `needsFullResync`
- app restarts local match state from the manifest and requests `syncResponse(fromSeq: 1)`

This is the “safe reset” path for any divergence.

### Layer 11 — Match lifecycle recovery (missed `matchEnded` / match restart)

**Where:** `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`  

Some real-world failures look like “you missed a lifecycle event”.

We recover by accepting out-of-band signals:

- If the host’s `ping.activeMatchSessionID == nil` but a client thinks it’s still in a match → client assumes it missed
  `matchEnded` and resets to lobby.
- If the host reports a different `activeMatchSessionID` → client switches to that new match and requests a full sync.

### Layer 12 — Manual recovery (“Force Resync”)

**Where:** `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`  

If automatic recovery is not sufficient:

- Client can force a full resync (restart from manifest + sync from seq 1).
- Host can push a full sync snapshot to peers (best-effort convergence).

This is the escape hatch for field issues.

---

## 3) Reconnections: what happens in practice

### 3.1 Peer identity vs stable identity

- `PeerID` is transport-scoped and can change on reconnect.
- `ClientID` is stable (persisted by the app) and is used for seat ownership and pause attribution.

We converge mapping via out-of-band `hello` / `pong` / `clientStatus`.

### 3.2 “PeerLeft missed” (SharePlay reality)

SharePlay may not deliver `.peerLeft` promptly.

We still pause safely because:

- host heartbeats detect missing `pong`s (Layer 6), and
- clients pause when host heartbeats go stale (Layer 7).

### 3.3 Reconnect with new PeerID

On reconnect:

- client connects again and sends `hello`,
- host updates `PeerID ↔ ClientID` mapping,
- host pushes a sync snapshot on `hello` (idempotent per peer),
- client requests sync proactively if it already has a manifest.

---

## 4) Timing + knobs (tune here)

### Engine heartbeat (transport uncertainty)

**Where:** `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift` (`HeartbeatConfig`)

- `intervalSeconds = 1.5`
- `timeoutSeconds = 5.0`
- `initialGraceSeconds = 3.0`

### App stabilization debounce (local network transitions)

**Where:** `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift` (`NetworkStabilityConfig`)

- `stabilizationDebounceSeconds = 2.0`

---

## 5) UX mapping (what the player sees)

The HUD banner is derived from `MultiplayerSnapshot.matchState` and `MultiplayerPauseReason`.

Common messages:

- **Connection lost / Reconnecting…**: local transport is disconnected.
- **Host disconnected**: host heartbeats are stale.
- **Player disconnected**: host reports a specific seated player disconnect.
- **Stabilizing connection…**: host reports a specific seated player is unstable (explicit).
- **Syncing…**: full resync in progress.

---

## 6) Protocol versioning

We require exact protocol matches:

- `MultiplayerProtocolVersion.current` is bumped on breaking wire changes.
- Envelopes with mismatched versions are ignored.

**Important:** any change to `MultiplayerEnvelope` / `MultiplayerPayload` / manifest shapes requires updating *all peers*.

---

## 7) Tests and QA

### Automated tests

- `Modules/Multiplayer/Tests/MultiplayerCoreTests/MultiplayerEngineTests.swift`
  - pauses/resumes on `clientStatus`
  - ignores stale `clientStatus` sequences
- `HunterGatherers-iOS/Tests/MultiplayerNetworkStabilityDebounceTests.swift`
  - emits unstable immediately on change
  - emits stable only after debounce window

### Manual QA

- `Docs/QATests/SharePlay_Reconnect_Resync.md`
  - airplane mode reconnect
  - mid-move optimistic placement safety
  - force resync escape hatch

