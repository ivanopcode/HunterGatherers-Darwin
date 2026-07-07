# Flight Logbook — Tundra Clans

> Institutional memory. Concise, factual, high-signal.
> Newest entries first. One block per insight.

## 2026-07-07

### 0517 — FeatureID instability across rebuildTopology is a systemic hazard
- ROOT CAUSE: rotate/undo call `rebuildTopology` → `TopologyManager.reset()` renumbers ALL FeatureIDs; saga's `scoredFeatures` kept stale IDs → closed menhir forests re-granted bonus turns, recycled IDs suppressed real scoring.
- FIX: `GameLoopSaga.remapFeatureIDs` maps IDs across rebuilds via stable (coordinate, connectionID); occupants re-applied in sorted order (wire-format `occupantIndex` now deterministic across peers); state synced via new `GameAction.setScoredFeatures`.
- NOTE: any future saga/app state keyed by FeatureID must be remapped after every rebuild — IDs do not survive rotate/undo.
- SCOPE: GameLoopSaga.swift (rebuildTopology), GameState.swift, GameAction.swift.
- STATUS: resolved; regression test `rotationRebuildDoesNotRegrantMenhirBonus`.

### 0516 — TopologyManager merged at most one neighbor connection per edge
- ROOT CAUSE: `matchNeighborConnection` returned first match + `consumed` set → a grassland wrapping a river spring (owns both flanking slots) merged with only one bank; meadows stayed split, open connectors stale.
- FIX: `matchNeighborConnections` joins every physically-contacting compatible pair; connector arithmetic stays exact (verified: 3+3 slots on an edge consume exactly 6).
- FINDING: `Specs/tile_db_new.json` carries data workarounds for this old limitation — START_01 meadow split into two connections + `menhir: true` on start forest, both contradicting Docs/1 §6. Can now be reverted to documented topology.
- SCOPE: TopologyManager.swift:101-141, 313-339; tests TopologyWrapConnectionTests.swift.
- STATUS: code resolved; tile_db_new data reconciliation pending.

### 0515 — Special-tile effects were not persisted/reverted symmetrically
- ROOT CAUSE: hunting-trap "scavenged" animals never removed from topology → final grassland scoring counted them again (every trapped animal worth double); logboat/trap immediate points not taken back on undo → free double-scoring loop via place → undo → re-place.
- FIX: `TopologyManager.removeAnimals` + saga `ScavengeRecord` keyed by coordinates (survives rebuilds, dropped when the trap tile is undone); `ImmediateBonusRecord` reverts points on undo; shaman now single-use per placement, removal by identity (`removeFirstOccupant`), refund only on success, undo restores the returned meeple.
- SCOPE: GameLoopSaga.swift (resolveImmediateActions, undoCommittedTilePlacement, returnMeeple), TopologyManager.swift, MenhirActionResolver.swift (contributions), ScoreTypes.swift.
- STATUS: resolved; tests `huntingTrapAnimalsAreNotScoredAgainAtGameEnd`, `undoRevertsLogboatBonus`, `shamanReturnsOnlyOneMeeplePerPlacement`.

### 0514 — Multiplayer: match lifecycle signals trusted from any peer
- ROOT CAUSE: `handlePing` teardown/switch blocks ran for pings from ANY sender; a manifest-less self-elected lobby host (late joiner / crash relaunch with lexicographically-lowest PeerID) broadcasting `ping(activeMatchSessionID: nil)` destroyed the active match on every device and cleared persisted restore records.
- FIX: lifecycle + heartbeat blocks now require `ping.clientID == manifest.hostClientID` (MultiplayerEngine.swift handlePing).
- FIX: `commit()` no longer throws after the log append (broadcast failure = best-effort, peers gap-sync) — eliminates ghost moves rejected-but-committed; `handleHello` drops `lastClientStatusByClientID` record (restarted client's status seq restarts at 1 — match could stay paused forever); `Dictionary(uniqueKeysWithValues:)` on network payloads replaced with `uniquingKeysWith` (remote crash).
- SCOPE: MultiplayerEngine.swift, GameBoard+Container.swift:168.
- STATUS: resolved; tests `manifestlessLobbyHostPingDoesNotTearDownActiveMatch`, `clientStatusStableAfterRestartUnpausesMatch`.

### 0513 — Blocking IO on an actor's executor deadlocks the actor permanently
- ROOT CAUSE: `StdIOCaptureService.pump()` ran `while true { Darwin.read(...) }` (no suspension points) as an actor-isolated Task → actor executor monopolized → `stopCapture`/`makeExportCopy` queued forever; log export hung, hung tasks accumulated every match.
- FIX: pump moved to `Task.detached` with value-captured FDs and local byte accounting; `stopCapture` releases pipe write ends first (pump hits EOF), joins the pump, then closes descriptors.
- NOTE: pattern to avoid repo-wide — blocking syscall loops must never run actor-isolated.
- SCOPE: StdIOCaptureService.swift.
- STATUS: resolved.

### 0512 — Audit follow-ups not fixed in this pass
- FINDING: wildfire (tigers = 0) and pit-trap (zone 2x + zone-aware tiger order) end-game modifiers unimplemented (Docs/1 §4.2.B) — feature-sized scorer work.
- FINDING: authoritative payloads (`commandCommitted`/`syncResponse`/`manifest`/`matchEnded`) accepted from any sender; validator skips turn-ownership (RFC §12); desync recovery replays the tainted persisted prefix and hides divergence; WAL ordering tasks already on board (STORY-260211 multiplayer-match-restoration).
- FINDING: `tile_db_new.json` ships 97 tiles / 80 regular vs documented 95/78; validating loader path never invoked in production.
- STATUS: pending; full list with file:line in `.temp/tasks.md` + `.temp/research/*.md`.
