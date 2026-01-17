# HunterGatherers-Darwin Multiplayer Architecture RFC

**Status:** Draft (RFC)  
**Last updated:** 2026-01-14  
**Primary priority:** SharePlay (internet)  
**Secondary options:** MultipeerConnectivity (LAN), Dedicated Server (WebSocket)  
**Future options:** Nearby via Network.framework / other transports

---

## 1. Summary

This RFC proposes a multiplayer architecture for **Tundra Clans** that:

1. Preserves the project’s existing **DDD** boundaries and **Darwin Relux** unidirectional data flow.
2. Keeps the **Core Engine** (`Modules/HunterGatherersCore`) completely networking-agnostic.
3. Supports multiple multiplayer “transports” behind a single abstraction, with **SharePlay** as first-class.
4. Uses a **host-authoritative, ordered command log** as the primary sync strategy, with **log-based full resync** and **desync detection** for resilience.

The design is intentionally modular: the game engine remains pure, while networking lives in a dedicated bounded context that emits *domain commands* into the game loop through a strict routing layer.

---

## 2. Background (Current Architecture)

The current game flow is:

- UI dispatches **Relux Effects** (e.g., `GameEffect.placeTile`, `GameEffect.placeMeeple`).
- `GameLoopSaga` applies effects and emits **Relux Actions** (e.g., `GameAction.updateBoard`, `GameAction.setPhase`).
- `GameState` reduces actions and becomes the single source of truth.

Key properties of the current design:

- `GameLoopSaga` owns critical runtime state such as **deck order**, current tile, active player rotation, bonus turns, etc.
- `HunterGatherersCore` includes complex topology/scoring logic and should remain platform-agnostic.
- Containers dispatch actions/effects; SwiftUI views remain presentation-only.

Multiplayer must integrate without violating:

- “Side effects live in Sagas, not Reducers”
- “UI never computes rules/scoring”
- “Core engine does not import networking frameworks”

---

## 3. Goals / Non-Goals

### 3.1 Goals

- **Transport-agnostic multiplayer**:
  - **SharePlay** (priority 1)
  - **MultipeerConnectivity** (local network)
  - **Dedicated server** (WebSocket; relay or authoritative)
  - Future “nearby” transports without redesign

- **SOLID / DDD compliance**:
  - Single Responsibility per module
  - Open/Closed for new transports and future matchmaking modes
  - Dependency Inversion: game loop depends on transport abstractions, not implementations

- **Deterministic gameplay correctness**:
  - Every committed player intent is applied in the same order for all peers.
  - Late join/reconnect can catch up safely.

- **Testability**:
  - In-memory transport + deterministic “2 peers play a game” tests.

### 3.2 Non-Goals (for initial releases)

- Real-time spectators, replays as a product feature (command log enables it later).
- Host migration (can be added later; see Open Questions).
- Host-driven seat reassignment (substituting a disconnected player mid-match) is v2.
- Anti-cheat beyond host/server authority validation (server-authoritative is optional later).

---

## 4. Core Approach

### 4.1 Replicate deterministic commands (not UI actions)

We will **not** send raw `GameEffect`/`GameAction` over the wire.

Instead we define a stable, versioned **`GameCommand`** model that represents **player intent** and maps to internal engine effects.

Examples:

- `placeTile(coordinate, rotation)` (rotation is part of the committed move)
- `placeMeeple(featureID, pose, coordinate, connectionID)`
- `placeHut(featureID, coordinate, connectionID)`
- `passMeepleAction`

**Design rule:** treat draft rotation previews, hover highlights, and other “in-progress UI” as local-only state. Multiplayer replicates only the final committed move.

**Implementation note (Jan 2026):** the UI may show a local-only “optimistic placement” overlay for tile placement to keep
interaction snappy, but it is never applied to the game loop locally. It is correlated to a per-move `commandID` and is
cleared only when the corresponding command is committed/rejected (or when the match pauses/resyncs).

### 4.2 Host-authoritative sequencing (works across all transports)

We standardize on a single authority per session:

- **Host-authoritative** for SharePlay and P2P (Multipeer).
- **Server-authoritative** is a future option for dedicated server mode.

Protocol shape:

1. Client submits `CommandProposed(command, clientCommandID)`.
2. Authority validates (turn ownership, legality) and replies with `CommandCommitted(seq, command, clientCommandID)`.
3. All peers apply committed commands strictly by `seq` order.

This avoids optimistic local apply/rollback complexity for a turn-based game.

### 4.3 Robustness principle: never “play in the void”

Real-world transports (SharePlay especially) can temporarily stop delivering events without immediately producing a clear
`.peerLeft`/`.disconnected` notification.

**Hard rule (v1):** if connectivity is uncertain, the match **pauses** and **local input is disabled** until the session
is confidently consistent again.

We enforce this through:

- **Host heartbeats** (ping/pong) with timeouts.
- **Host-reported pause reason** (host decides which seated player is missing).
- **Out-of-sync command rejection** (clients must be in the same `baseSeq` as host before host commits).
- **Desync detection** (host sends a digest of the applied command log; clients compare and trigger a full resync).

---

## 5. Bounded Contexts & Modules

### 5.1 Bounded contexts

- **Game Engine Context**: existing `HunterGatherersCore` + `HunterGatherersGameLoop`
- **Multiplayer Context**: new packages responsible for connectivity, session orchestration, sync, and routing

The multiplayer context communicates to the game loop only through:

- `GameCommand` (domain intent)
- `GameSync` (resync snapshots / hashes)

### 5.2 Implemented package structure (current)

This RFC is implemented as a single SwiftPM package with multiple products:

```
Modules/Multiplayer/
  Package.swift
  Sources/
    API/        # MultiplayerAPI (wire models + transport protocol + commands)
    Core/       # MultiplayerCore (transport-agnostic MultiplayerEngine)
    SharePlay/  # MultiplayerSharePlay (GroupActivities transport adapter)
  Tests/
    MultiplayerCoreTests/
```

- `MultiplayerAPI` contains only contracts and Codable models.
- `MultiplayerCore` contains the session/ordering/resync logic and does not import Apple networking frameworks.
- `MultiplayerSharePlay` adapts GroupActivities to `MultiplayerTransport`.
- App bridging (Relux saga + UI) remains in `HunterGatherers-iOS/App/Multiplayer`.

---

## 6. Relux Integration (Keeping UDF and avoiding double-processing)

### 6.1 Problem: “Two sources of truth for input”

If UI continues dispatching `GameEffect.placeTile(...)`, both the local engine saga and the multiplayer saga could react, causing:

- accidental “local execution” on clients
- race conditions / duplicate commits

### 6.2 Implemented routing (current)

We currently route at the **SwiftUI Container** boundary:

- In hot-seat mode, containers dispatch `GameEffect.*` directly.
- In SharePlay match mode, containers dispatch `MultiplayerEffect.submit(GameCommand)`.
- `MultiplayerSaga` listens to `MultiplayerEngine.events` and applies only **committed** commands by dispatching
  the corresponding `GameEffect.*` into the existing `GameLoopSaga` pipeline.

This preserves UDF and ensures the engine is still the single executor of game rules.

### 6.3 `GameInputRouting` (UI stays stable)

UI containers call an injected router:

```swift
protocol GameInputRouting: Sendable {
    func submit(_ command: GameCommand) async
}
```

We may still introduce an explicit router abstraction later, but the current code already keeps views pure and dispatching
in containers.

---

## 7. Session Manifest & Compatibility

We require a **Session Manifest** to ensure every peer is playing the same rules/content.

### 7.1 Manifest contents

At minimum:

- `protocolVersion`
- `sessionID`
- `rulesVersion` (app build semantic version + a multiplayer rules schema version)
- `tileDatabaseIdentity` (mode + hash)
- `players` mapping:
  - list of `PlayerColor` “seats” and controlling identity (v1: stable `ClientID`)
  - local vs remote players (`PlayerType.remoteNetwork` already exists)
- `startTileID`, `startCoordinate`
- `deckOrder` (explicit list of tile IDs in draw order)

The authority generates the manifest and distributes it:

- on session start
- on late join
- on resync

If manifest is incompatible, the client must reject the session with an explicit error (UI-friendly).

### 7.2 Compatibility reject rules (must-have)

Handshake must reject sessions when:

- `protocolVersion` is incompatible.
- `tileDatabaseIdentity.hash` mismatches (peers have different tile DB content).
- `rulesVersion` is incompatible (if the rule set changed in a gameplay-impacting way).

### 7.3 Identity, seats, and v2 “seat reassignment”

**Terminology**

- `PeerID`: transport-level identity (SharePlay participant, Multipeer peer, server connection). **Ephemeral**; do not assume it survives reconnects.
- `Seat`: a game-level slot (in v1 this is effectively `PlayerColor`) used to decide whose turn it is and which inputs are allowed.
- `ClientID` (v1): app-level stable identity, persisted locally (e.g. Keychain). Used to reclaim seats after reconnect.

**Why this matters**

To keep the architecture SOLID and transport-agnostic, the game should reason about **seats**, not transport identities.
The multiplayer layer maps `PeerID` → `ClientID` (v1) → `Seat`.

**v2 capability: seat reassignment**

When a player leaves mid-match, the host can assign that seat to a different participant:

- Host commits a session-level command like `seatReassigned(seat: PlayerColor, to: ClientID?)`.
- All peers update their “who controls what seat” mapping.
- Game commands continue to be committed in order; only “who may propose commands for a seat” changes.

This keeps deterministic game state replay intact while allowing a better UX for disconnects and “swap-in” players.

---

## 8. Wire Protocol (Transport-agnostic)

### 8.1 Envelope (current)

All transports exchange a single versioned envelope type:

- `protocolVersion` (currently exact-match)
- `sessionID` (scopes lobby vs match)
- `sender` (`PeerID`)
- `messageID` + `sentAt`
- `payload` (`MultiplayerPayload`)

Important session scoping rules:

- **Lobby session** uses a fixed sentinel UUID: `00000000-0000-0000-0000-000000000000`.
- **Match session** uses `SessionManifest.sessionID` (new UUID per match).
- **Out-of-band payloads** (`hello`, `ping`, `pong`) are processed even when `sessionID` doesn’t match the current match.

### 8.2 Ordering rules

- Only `commandCommitted` participates in the canonical `seq` ordering.
- Clients apply commands strictly in ascending `seq`.
- If a client detects a gap (received `seq = n` but has applied only up to `n-2`), it requests `syncResponse(fromSeq: n-1)`.

### 8.3 Idempotency

- `messageID` + `seq` are used to deduplicate.
- `commandID` allows the proposer to correlate a `commandCommitted` with their original UI intent.

`commandID` also powers UI reconciliation for optimistic state:

- UI creates a `commandID` when it starts optimism (e.g. optimistic tile placement overlay).
- The engine forwards that `commandID` in `commandProposed`, and the host echoes it in `commandCommitted` or `rejectCommand`.
- UI clears optimistic state only when it sees `commandCommitted(commandID)` / `rejectCommand(commandID)` (or on pause/resync).

This prevents both “stuck optimism” and “I don’t know which move got committed after reconnect”.

### 8.4 Canonical flows (sequence diagrams)

**Propose / Commit (host-authoritative)**

```text
Client -> Host: commandProposed(commandID, baseSeq, command)
Host   -> All:  commandCommitted(seq, commandID, command)
All    -> All:  apply(command) when seq is next
```

**Late join / resync**

```text
Joiner -> Host: syncRequest(fromSeq: lastAppliedSeq + 1)
Host   -> Joiner: syncResponse(manifest, committedCommands[fromSeq...])
Joiner -> Joiner: apply until caught up, then enter live mode
```

### 8.5 “Never play in the void”: baseSeq proposal validation

To prevent a temporarily disconnected client from proposing a command based on an outdated command log:

- `commandProposed` includes `baseSeq` (the proposer’s last applied sequence number).
- The host rejects proposals where `baseSeq != host.lastAppliedSeq` and sends a targeted `syncResponse`.

This is transport-agnostic and works for SharePlay’s delayed participant updates.

### 8.6 Desync detection and recovery

The host periodically sends heartbeats:

- `ping(activeMatchSessionID, lastAppliedSeq, appliedCommandsHash, pausedClientID)`

Clients:

- pause if host heartbeat is stale
- pause if host reports a paused seat (`pausedClientID`)
- compare `appliedCommandsHash` when `lastAppliedSeq` matches; if hashes differ, enter `.resyncing`
  and trigger a **full resync from seq 1**

---

## 9. Sync Strategy: Command Log first, Full Resync (v1)

### 9.1 Why full resync exists

Even with ordered commits, real networks can create cases where a client misses an important lifecycle message, or where
non-deterministic values leak into sync-relevant state. SharePlay can also delay peer status updates.

v1 chooses a conservative strategy:

- detect the risk early (heartbeat + hash)
- pause the match
- rebuild from a known-good manifest + authoritative command log

### 9.2 Strategy (v1)

1. **Primary:** apply ordered committed commands and run the normal game loop.
2. **Detection:** host broadcasts `appliedCommandsHash` in heartbeat.
3. **Recovery:** on hash mismatch or other detection, client restarts from the manifest and requests the full committed log.

### 9.3 Determinism contract (what “same state” means)

For multiplayer correctness and tests, define a **sync-relevant** view of state and compute any drift hashes from that view only.

Examples of sync-relevant fields:

- turn/phase (`phase`, `activePlayerIndex`, bonus status)
- player scores and inventory
- deck state / remaining deck order (or counts, depending on the mode)
- placed tiles (`BoardSnapshot` contents: tile IDs + coordinates + rotations)
- topology/scoring progress as needed for validation (`TopologySnapshot`, `scoredFeatures`)

Examples of local-only / non-authoritative fields:

- ephemeral HUD messages (`placementMessage`)
- logs with time/UUID (`GameLogEvent.id`, `GameLogEvent.timestamp`)
- debug overlays and UI preferences

Known determinism risks in the current codebase include runtime-generated identifiers (e.g. `UUID()` usage in topology/system
identifiers). v1 addresses this by being willing to **pause + rebuild** when a desync is detected.

**Future (v2):** if log replay becomes too large, introduce a compact “sync snapshot” DTO or `GroupSessionJournal` transfer.

### 9.4 Manual recovery (Force Resync)

Even with a good protocol, SharePlay can temporarily misbehave (missing/delayed participant updates, transient targeted-send
failures during reconnect churn). v1 includes a UI-only escape hatch:

- **Force Resync** button requests convergence by restarting local match state from the host’s authoritative manifest + log.
- Host can also push a full sync snapshot to all peers as a best-effort “unstick everyone now”.

Manual QA script: `Docs/QATests/SharePlay_Reconnect_Resync.md`

---

## 10. Transport Abstraction

### 10.1 Transport protocol (DIP boundary)

Transports should be minimal and capability-driven:

```swift
public protocol MultiplayerTransport: Actor {
    nonisolated var id: String { get }
    nonisolated var capabilities: TransportCapabilities { get }

    nonisolated var events: AsyncStream<MultiplayerTransportEvent> { get }
    nonisolated var incomingEnvelopes: AsyncStream<MultiplayerEnvelope> { get }

    func connect() async throws
    func disconnect() async

    func send(_ envelope: MultiplayerEnvelope, to peers: Set<PeerID>) async throws
    func broadcast(_ envelope: MultiplayerEnvelope) async throws
}
```

Transport implementations are responsible for:

- translating transport-native peer IDs into `PeerID`
- maintaining connection lifecycle and discovery/invites where applicable

### 10.2 SharePlay (priority 1)

Key design constraints:

- Messages are “session scoped” and participants can join late.
- Do not assume a late joiner received earlier messages; always send manifest + log on join.
- Use reliable delivery mode for `commandCommitted` and `manifest`.

Implementation notes (Jan 2026):

- SharePlay can delay or miss `.peerJoined` / `.peerLeft` updates; treat `hello` as a reliable “I exist” signal and push a sync
  snapshot from the host on `hello` (idempotent per peer to avoid feedback loops).
- During network transitions, `GroupSession.state` can enter a transient `.waiting` state; map it to a degraded/connecting state
  so higher layers pause input.
- Targeted sends can temporarily fail during participant churn; fall back to broadcast for critical “unblock” messages (sync snapshot,
  pong) when needed.

### 10.3 MultipeerConnectivity (LAN)

- Use `MCSession` reliable mode for authoritative messages.
- Discovery/invite UI is separate from gameplay; treat it as lobby/session UI.
- Late join requires explicit sync (same as SharePlay).

### 10.4 Dedicated Server (Internet)

Two modes:

1. **Relay server (fastest to ship)**
   - server handles rooms, presence, log persistence for reconnect
   - host still validates/commits

2. **Server-authoritative (most robust/secure)**
   - server validates/commits and becomes authority
   - clients become thin and cannot cheat

Client implementation stays the same because the authority role is abstracted.

### 10.5 Nearby “Wi‑Fi Aware” / future transports

We intentionally model “nearby” as “just another transport”.

If Apple-provided Wi‑Fi Aware APIs are unavailable/insufficient, we can implement a nearby transport using `Network.framework` (Bonjour/NWBrowser/NWListener) behind the same interface.

---

## 11. Multiplayer Engine (Transport-agnostic)

`MultiplayerCore` contains an actor (or small cluster of actors) that owns session logic:

- host/client role
- peer list + player mapping
- manifest distribution
- ordered commit log
- resync handling

Suggested components:

- `SessionCoordinator` (actor): lifecycle, role, peer updates
- `CommandAuthority` (host/server): validate + commit ordering
- `CommandReplicator` (client): propose, wait, apply commits
- `SyncManager`: resync requests/responses, snapshot restore

### 11.1 Implemented engine (current)

The shipped `MultiplayerEngine` actor currently owns:

- lobby host election (lowest `PeerID`)
- `PeerID` ↔ `ClientID` mapping via `hello`/`pong` handshake
- lobby state replication (host broadcasts `lobbySnapshot`)
- match authority (host commits, clients propose)
- strict ordering, gap detection, retrying `syncRequest`
- host heartbeat + pause determination
- desync detection via command-log digest
- recovery hooks (`needsFullResync`, `beginFullResyncFromStart()`)

Robustness additions (Jan 2026):

- reconnect recovery: when a client reconnects and already has a manifest, proactively request `syncResponse(fromSeq: lastAppliedSeq + 1)`
- host resync assist: when the host receives `hello` during an active match, send a sync snapshot to that peer (idempotent)
- manual recovery: host can broadcast a full sync snapshot (used by the UI “Force Resync” control)

---

## 12. Validation & Authority

Authority must validate:

- It is the correct player’s turn (`activePlayerIndex` / mapped `PlayerColor`).
- The command is legal (placement validation, piece availability).

We should prefer “validate inside the game loop” rather than duplicating rules in multiplayer:

- Authority receives `GameCommand`.
- It routes to the same internal execution path used by single-player.
- If execution fails, it responds with `rejectCommand(reason)`.

---

## 13. UI/UX Implications (High-level)

Add a multiplayer lobby flow with:

- mode selection (SharePlay, Local Network, Server)
- player mapping (peer ↔ color)
- connection state indicators (connecting/connected/paused)
- “waiting for host” and “syncing…” states

Maintain the existing container/view separation:

- containers dispatch `MultiplayerEffect` (or `GameEffect` in hot-seat)
- views remain pure and call callbacks

---

## 14. Security & Privacy

### 14.1 SharePlay

- Transport security is provided by Apple.
- Still treat peers as untrusted for game commands: only authority commits.

### 14.2 Dedicated server

- Use authenticated sessions (room tokens).
- Authority validation prevents most cheating.
- Optional later: server-authoritative mode for anti-cheat and persistence.

---

## 15. Testing Strategy

### 15.1 In-memory transport

Add `InMemoryTransport` for deterministic tests:

- simulate multiple peers
- inject packet reordering/drops to validate resync logic

### 15.2 Deterministic replay tests

At minimum:

- “host + client apply same committed commands → stable gameplay hash matches”
- “late joiner gets manifest + log → matches host”
- “gap detection triggers resync and recovers”

### 15.3 Serialization tests

- encode/decode `Envelope`, `GameCommand`, `SessionManifest` across versions (golden tests).

---

## 16. Rollout Plan (Phased)

1. **Phase 0 (Design lock-in + determinism hardening)**
   - finalize this RFC, choose authority model for server mode, decide host migration stance
   - enforce the “committed move is self-contained” rule (e.g. `placeTile` must use the command’s rotation)
   - add multiplayer determinism tests for “no legal placement → requeue” and bonus-turn flows

2. **Phase 1 (Core foundations)**
   - implement `MultiplayerCore` protocol + command models + in-memory transport + tests
   - integrate container-level routing: hot-seat uses `GameEffect.*`, multiplayer uses `MultiplayerEffect.submit(GameCommand)`

3. **Phase 2 (SharePlay MVP)**
   - implement `MultiplayerSharePlay` transport
   - lobby UI + join/sync flow

4. **Phase 3 (MultipeerConnectivity)**
   - implement `MultiplayerMultipeer` transport

5. **Phase 4 (Dedicated server)**
   - implement `MultiplayerWebSocket` transport
   - decide relay vs server-authoritative (or support both)

---

## 17. Open Questions / Decisions Needed

1. **Host migration:** if host disconnects mid-game, do we end the session, pause, or elect a new host?
2. **Multiple local players per device:** allow “2 players on iPad + remote peers”?
3. **Dedicated server mode:** relay (simpler) vs server-authoritative (secure) vs both?
4. **Canonical snapshot format:** what fields are authoritative, and which are local-only (logs, debug)?
5. **Drift detection:** what “stable hash” should we use, and how often do we check it?
6. **Seat reassignment (v2):** can host reassign a disconnected seat to a new participant, and what happens if the original player returns?

---

## Appendix A: Data Flow (Reference)

```text
SwiftUI Container
   ├─ hot-seat: dispatch GameEffect.*
   └─ multiplayer: dispatch MultiplayerEffect.submit(GameCommand)

MultiplayerTransport (SharePlay / Multipeer / WebSocket)
   └─ incoming MultiplayerEnvelope stream
       └─ MultiplayerEngine (ordering/resync/heartbeat)
           └─ MultiplayerSaga
               ├─ updates MultiplayerState snapshot
               └─ on readyToApply(committed command): dispatch GameEffect.* into GameLoopSaga
```

## Appendix B: Platform requirements checklist (validate during implementation)

These items must be validated against current Apple tooling and project settings before shipping:

- SharePlay: GroupActivities capability / entitlements and an appropriate `GroupActivity` definition.
- Local network: `NSLocalNetworkUsageDescription` (and Bonjour config if discovery uses it).
- Internet server: ATS settings (if needed), auth tokens, reconnect policy, and privacy disclosures.
