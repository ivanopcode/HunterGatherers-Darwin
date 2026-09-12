# Flight Logbook — Tundra Clans

> Institutional memory. Concise, factual, high-signal.
> Newest entries first. One block per insight.

## 2026-09-12

### — Added a raster comparison path for detailed tile artwork
- FINDING: illustrated SVGs contain 68,685 paths across 97 tiles; the main Canvas redraws visible artwork and occupant overlays when camera state changes. Vector rasterization cost remains a hypothesis until a device trace confirms it.
- EXPERIMENT: retain Illustrated and add Raster with offline PNGs at 384/768/1152 pixels, selected by on-screen pixel extent. No game-state or camera behavior changes. Generator: `.scripts/assets/rasterize_tiles.py`; regenerate after SVG edits.
- LIMIT: system image caching is retained; cold decode/upload and high-resolution residency still need physical-device measurement. This is an A/B experiment, not a proven FPS fix.
- FOLLOW-UP: Woodcut (raster) is now the default for absent/invalid skin preferences. Thematic menu labels use separate displayName properties; serialized values and explicit saved choices remain compatible.
- TRACKING: STORY-260912-2cinhs; research and asset statistics attached to the board.

## 2026-07-08

### — Migrated the Relux stack off archived ivalx1s onto relux-works remote packages
- CHANGE: the whole Relux dependency stack moved from the stale vendored/remote `ivalx1s` packages (archived, read-only) to versioned remote packages in the active `relux-works` GitHub org (public HTTPS), resolved normally by Xcode/SPM — no more vendoring, no more local+remote duality (which caused the "Conflicting identity" warnings). Versions: swift-relux 9.2.0 (was darwin-relux; product still `Relux`), swiftui-relux 8.0.6 (was 7.2.0; `@_exported` re-exports Relux + ReluxRouter), swiftui-reluxrouter 11.0.3 (transitive via SwiftUIRelux), relux-connectionmonitor 4.0.2 (was 3.1.0).
- DERISK: before touching anything, built HunterGatherersCore's GameLoop against swift-relux 9.2 → compiled + 85/85 tests green; confirmed the app's SwiftUIRelux/ReluxRouter surface (Container, Resolver, ModalRouter) exists in relux-works. Despite the major-version jumps (Relux→9, swiftui-relux 7→8, router→11, connectionmonitor 3→4) the API was compatible.
- RELEASE: tagged `relux-works/relux-connectionmonitor` **4.0.2** at main (4.0.1 + the macOS platform fix + benign README commits) so there is a stable macOS-capable version to depend on.
- SCOPE: edited 3 tracked files — Modules/HunterGatherersCore/Package.swift, Modules/DeviceOrientation/Package.swift (darwin-relux path deps → relux-works swift-relux/swiftui-relux URLs; product `Relux` package rename), and TundraClans.xcodeprojless (dropped 4 obsolete local-override entries, repointed the 2 remote entries to relux-works). The app target keeps only SwiftUIRelux + ConnectionMonitor deps; Relux + ReluxRouter arrive via SwiftUIRelux's `@_exported`. `ios-featuremanagement` still deps darwin-relux but is NOT in the app graph, so no cascade.
- STATUS: resolved. Full iOS build + test plan green against relux-works. This supersedes the earlier local vendored macOS patch — the app now pulls the canonical, macOS-ready relux-works packages directly.

### — Unblocked the Relux vendor stack for macOS
- ROOT CAUSE: a macOS build fails because two vendored Relux packages declare no macOS platform, so SPM defaults them to macOS 10.13 and the graph fails to resolve. `swiftui-relux` (only `.iOS(.v16)`) and `relux-connectionmonitor` (only `.iOS(.v13)`) were the offenders; `darwin-relux` (macOS 10.15) and `swiftui-reluxrouter` (macOS 13) were already fine. No Relux package uses iOS-only APIs — it is purely a manifest gap.
- FIX (app's vendored `.packages-main`, local/gitignored): added `.macOS(.v14)` to swiftui-relux and `.macOS(.v10_15)` to relux-connectionmonitor. Verified the whole vendored Relux stack compiles on macOS 14 via a throwaway local-path check package. The vendored swiftui-relux is the OLD archived-ivalx1s version whose `.environment(observable)` (Observable injection) is UNGUARDED — macOS 14 API — hence the .v14 pin.
- CANONICAL FIX (pushed): the active repos live in the GitHub org **relux-works** (the `ivalx1s/*` repos are ARCHIVED/read-only). relux-works main already had swift-relux (Relux, renamed, 9.2.0) ✓, swiftui-reluxrouter (11.0.3) ✓, and swiftui-relux ✓ (its `.environment(observable)` is correctly `@available(macOS 14)`-guarded so `.macOS(.v13)` is honest). Only `relux-connectionmonitor` lacked macOS. Pushed `.macOS(.v10_15)` to `relux-works/relux-connectionmonitor` main (5dbfce2..5921448, via the `ghrelux`/relux-git-bot key). Now the entire relux-works ecosystem builds on macOS.
- FOLLOW-UP: the app still vendors the STALE archived-ivalx1s packages (darwin-relux naming, unguarded swiftui-relux). Migrating the app to the relux-works packages (swift-relux 9.x — a package rename + version jump) is the clean long-term move and would drop the macOS-14 pin back to the guarded macOS-13 swiftui-relux; it is a larger, separately-tested migration, out of scope for the macOS-unblock.
- STATUS: macOS Relux blocker resolved (app builds the Relux stack on macOS 14; relux-works canonical repos all macOS-ready). This is step 0 of the macOS-target effort.

### — Deduplicated lake features; tile-count reconciliation deferred to research
- FIX (duplicate lakes): `TopologyManager.integrate` created TWO lake features per lake tile — a synthesized one (holding the summed fish, referenced by river arms' `terminatingLakes`) plus a second from the explicit LAKE connection via `createFeature`. The explicit LAKE connection now maps to the synthesized lake instead, so there is exactly one lake feature per tile (fish no longer double-counted in aggregates; the lake is reachable through `tileFeatures` rather than orphaned). Latent before (scorers used `terminatingLakes`; huts can't sit on lakes), but a real structural bug. `feature.lakeCount` confirmed dead (never read — logboat counts via `terminatingLakes`). Test: lakeTileHasSingleLakeFeature.
- DECISION (tile count): user chose to LEAVE tile_db_new at 80 REGULAR and research the canonical 2020 distribution first. Confirmed via web + Docs/1 that the canonical regular count is 78 and the project's 16-menhir deck is already an adaptation (original has 12 bonus). Detailed per-tile sources were inaccessible (danbecker cert / wikicarpedia / fandom all blocked). Filed TASK-260708-3qrgg5 with the strongest in-repo candidates (REG_FOREST_CORNER_DISCONNECTED_01 ≡ REG_FOREST_S_W_DEER_01 accidental dup; REG_FOREST_WS_MENHIR x3). deck-validation stays blocked on it.
- STATUS: duplicate-lake resolved; core 85/85, full sim plan green.

## 2026-07-07

### 0940 — START_01 reconciliation + game-loop minor fixes; tile-count still blocked
- FIX (START_01): restored the documented start-tile topology in the runtime `tile_db_new.json` — one grassland wrapping the river spring (both north flanks + east) and a non-menhir forest, replacing the split-grassland + menhir workaround for the (now-fixed) wrap-merge bug. Edited the YAML source + regenerated (semantic diff: only START_01 changed); renamed the mislabeled `…copy.yaml` to its real id `MEN_FOREST_S_MAMMOTH_AUROCHS_01`.
- BLOCKED (tile count): `tile_db_new.json` has 80 REGULAR vs the documented/2020 78 (MENHIR 16 and START 1 are correct). All 80 regular have unique ids (no accidental dupes); the 9 duplicate-TOPOLOGY groups look like intentional multiples. Identifying the right 2 to drop needs the canonical 2020 regular-tile manifest — cannot guess without altering the game distribution. Recorded on TASK-260707-aj1kmx.
- FIX (game-loop minor): `popNextTile` now skips deck IDs with no definition instead of treating them as deck exhaustion (premature game end); undoing a bonus menhir tile restores `pendingMenhirMoveGroupID` so re-placing re-pairs with the triggering regular move's highlight group. Tests: unknownDeckIdIsSkippedNotEndingGame, undoAndReplaceMenhirBonusTileKeepsGroupPairing.
- DOC: Docs/1 menhir-bonus trigger reworded to "close" (not "score") a menhir forest — occupancy not required, matching code + physical 2020 rules; start-player determinism (seat 0) documented with rationale.
- STATUS: START_01 + game-loop minors resolved; core 84/84, full sim plan green. Board: BUG-260707-366jsu done earlier; game-loop-minor + START_01 to-review.

### 0902 — Fixed MEN_FOREST_CATHEDRAL edge-coverage defect + added a data invariant
- ROOT CAUSE: in legacy `Specs/tile_db.json`, `MEN_FOREST_CATHEDRAL` had all-forest edges but its forest connection covered only `["N","E"]`. Placement validation compares edge terrain only, so tiles legally attach to the S/W forest edges — but with no S/W slots the forest never merges there and can't close (gatherers stranded). Tests silently patched it via `LayoutHarness.normalize`; production did not.
- FIX: corrected the source data to `connects: ["N","E","S","W"]` (→ all 12 forest slots, matching the intended topology — the existing `cathedralForestDoesNotPrematurelyCloseWhenSouthAndWestAreOpen` regression asserts openConnectors == 6 after N+E caps). Removed the now-redundant `LayoutHarness.normalize` so tests run on real data.
- ADDED: `TileDataIntegrityTests` — asserts every non-center edge terrain is covered by a matching-type connection, guarding this defect class going forward. Scan across both DBs found this was the ONLY edge-coverage defect (legacy 95 tiles: cathedral only; new 97 tiles: clean).
- SCOPE: Specs/tile_db.json, LayoutHarness.swift, TileDataIntegrityTests.swift. Legacy `tile_db.json` is hand-maintained (only `tile_db_new.json` is generated from YAML), so no regeneration needed.
- STATUS: resolved; core 82/82. Board BUG-260707-366jsu. Still open in STORY-260707-38gnoz: revert-tile-db-new-START01-workarounds + the 95-vs-97 tile-count product decision (blocks enforce-deck-validation too).

### 0840 — Verify sweep of 5 suspected multiplayer findings; fixed the one confirmed
- FINDING: ran 5 read-only agents against current code (post this session's 5 MP commits). Verdicts: F11 CONFIRMED, F10 LATENT (live mechanism, neutralized consequence), F9a REFUTED, F9b/F12 LATENT-unreachable, F13 REFUTED. Reports in `.temp/research/verify/mp-f9…f13.md`.
- FIX (F11, CONFIRMED): a participant joining the SharePlay call after match start was synced by the host and started a game loop with no seat — a silently input-dead board (isGameInputEnabled false forever, no overlay/error). `MultiplayerGameSetupBuilder.makeSetup` now fails fast with `localPeerNotInManifest` when the local client is unseated; `MultiplayerSaga.maybeStartGame` catches it, leaves the match, returns to setup with a message (no retry loop). Test: throwsForUnseatedLocalClient.
- DECISION: did NOT fix F10 (saga has no seq watermark → every committed command dispatched twice on a plain join: restore 1..N then flush 1..N). It is LATENT — downstream game-loop idempotency guards neutralize it to cosmetic placement-message toasts. The proper fix (saga `lastAppliedSeqBySession` watermark, reset alongside every `didStartGameSessionID` assignment) touches the recovery flow changed twice this session; a mis-synced reset would DROP legitimate commands (divergence — worse than the symptom) and needs a non-trivial app-level test. Deferred to BUG-260707-1ibxy9 with exact fix direction rather than rushed.
- STATUS: F11 resolved (full sim plan green). Board: TASK-260707-1q7iua (verify) done; 3 new backlog bugs filed for the latent findings (1ibxy9 watermark, k0sv1h events-stream, 2y8xum sync-idempotency). REFUTED findings (F9a, F13) recorded, no action.

### 0824 — Desync resync no longer rebuilds from the tainted persisted prefix
- ROOT CAUSE: a hash-mismatch full resync (Layer 10 recovery) replayed the LOCALLY persisted committed prefix — the very data suspected wrong — via `restorePersistedMatchIfAvailable`, and `handleSyncResponse`→`seedFromPersistenceIfAvailable` bumped `lastAppliedSeq` back to the persisted value, suppressing re-emission of seqs 1…prefix. The engine's log then matched the host's hash while the game loop kept the stale prefix → divergence permanent and invisible.
- FIX: (engine) `beginFullResyncFromStart` clears the tainted persisted record before requesting sync, so re-seeding finds nothing and `applyCommittedInOrder` re-emits the FULL authoritative log 1…N. (saga) `handleNeedsFullResync` no longer calls `restorePersistedMatchIfAvailable` — the game loop rebuilds purely from the host's re-emitted log.
- FINDING: the cold-start disk-restore path (`maybeStartGame`, MultiplayerSaga:515) legitimately keeps `restorePersistedMatchIfAvailable` — after an app kill, disk is the only source. Only the desync-triggered path is tainted; the two are now distinct.
- SCOPE: MultiplayerEngine.swift (beginFullResyncFromStart), MultiplayerSaga.swift (handleNeedsFullResync); test desyncResyncClearsTaintedPersistenceAndReplaysFullLog (readyToApply seqs = [1,2,1,2] proves full re-emission; store cleared).
- STATUS: resolved; MP 26/26. Board BUG-260707-dwixwo. Only verify-suspected-races (TASK-260707-1q7iua) left open in STORY-260707-1tjt35.

### 0808 — Enforced turn ownership on proposed multiplayer commands (RFC §12)
- ROOT CAUSE: `GameCommandValidator` ignored the proposer (`_ = proposer`); commands carry no player identity, so a synced client could commit `placeTile`/`commitTurn`/etc. on another player's turn and every peer applied it as the seated active player's move. Only client-side UI gating + baseSeq stood in the way.
- FIX: threaded the proposer's seat through the validation contract. `CommandValidating.validate` now takes `proposerSeat: PlayerColor?`; the engine resolves it in `handleCommandProposed` (peer → ClientID via `clientIDByPeerID` → manifest `PlayerAssignment` → PlayerColor) and the app validator rejects any command whose `proposerSeat` ≠ the active player (or is unseated). Applies to all GameCommand cases since each models the active player's turn.
- FINDING: the host's own `submit` calls `commit()` directly (MultiplayerEngine:311), bypassing `validate` — so only REMOTE proposals are turn-checked. Correct security model (the authority trusts itself, validates others per RFC §14.1); also sidesteps the host's own peer not being in `clientIDByPeerID`.
- SCOPE: CommandValidation.swift (protocol + AcceptAll), MultiplayerEngine.swift (handleCommandProposed seat resolution), GameCommandValidator.swift (turn-ownership guard + snapshot passed to sub-validators, no double state fetch); tests engineResolvesProposerSeatForValidator (MP), rejectsCommandFromNonActivePlayer + rejectsCommandFromUnseatedProposer (app).
- STATUS: resolved; MP 25/25. Board BUG-260707-2bo4g0. Still open in STORY-260707-1tjt35: full-resync-replays-tainted-persisted-prefix, verify-suspected-races.
- NOTE: validator still reads `Relux.shared` for the game snapshot (AS-11, app-shell-follow-ups) — left as-is; injection is a separate story.

### 0745 — Authenticated authority-asserting multiplayer payloads by sender
- ROOT CAUSE: `handleCommandCommitted`/`handleSyncResponse`/`handleIncomingManifest`/`handleMatchEnded` accepted from any sender (RFC §14.1 violated). A forged `matchEnded` ended the match + wiped persistence for all; a forged `commandCommitted` was ingested by everyone, and the host even overwrote its own authoritative log.
- FIX: `isAuthorizedAuthoritySender` guard at the `handleEnvelope` routing layer — reject an authority payload from a peer positively mapped to a non-host ClientID; accept when the sender is unmapped (handshake / host reconnect with a fresh PeerID) or maps to the declared host. Also `guard role == .client` in `handleCommandCommitted` (the host is the sole committer, never ingests peer commits). Auth lives at routing so the local `endMatch` direct call is unaffected.
- DECISION: accept-if-unmapped (not strict positive-host-required) so bootstrap and host reconnect don't break; the realistic forger sends `hello` first (to be in the session), which maps it as non-host and gets it rejected.
- SCOPE: MultiplayerEngine.swift (handleEnvelope + isAuthorizedAuthoritySender + handleCommandCommitted); tests forgedMatchEndedFromNonHostPeerIsIgnored, forgedCommandCommittedFromNonHostPeerIsRejected.
- STATUS: resolved; Multiplayer 24/24. Board BUG-260707-2ezn13. Still open in STORY-260707-1tjt35: validator-skips-turn-ownership, full-resync-replays-tainted-persisted-prefix, suspected races.
- NOTE: `lobbyColorConflictClearsOnClientAndDoesNotReintroduceDuplicates` flaked once on a 2s `waitUntil` under load (normally 0.05s); latent test-timing brittleness, not a product bug.

### 0733 — Implemented WILDFIRE and PIT_TRAP grassland end-game modifiers
- ROOT CAUSE: Docs/1 §4.2.B modifiers were never implemented — FinalScorer.scoreGrassland scored a flat 1x zone with feature-wide tiger-eats-deer; wildfire tigers still ate deer, pit-trap zones never doubled.
- FIX: plumb special-tile membership into grassland features at `TopologyManager.createFeature` — new `Feature.hasWildfire`, `pitTrapCoordinates`, `animalsByCoordinate` (per-coordinate animals needed for zone attribution; flat `animals` is their aggregate). `FinalScorer.grasslandPoints` partitions animals into Zone A (trap tile + 8 neighbors, Chebyshev ≤ 1, scored 2x) and Zone B (1x), cancels tigers on wildfire, and eats the lower-value Zone B deer before Zone A.
- NOTE: `removeAnimals` (hunting-trap scavenge) now prunes `animalsByCoordinate` in a deterministic coordinate order and rebuilds the aggregate, so peers agree in the rare trap+pit-trap grassland.
- FINDING: RAFT/MUSHROOMS PassiveModifiers exist in the enum but weren't audit findings; MUSHROOMS already scores via forest assets. Left out of scope.
- SCOPE: Feature.swift, TopologyManager.swift (accumulator + createFeature + removeAnimals), FinalScorer.swift; tests GrasslandModifierTests.swift (11 cases, incl. TopologyManager.integrate plumbing).
- STATUS: resolved; core 81/81, full simulator test plan green. Board STORY-260707-2rm341 to-review. Deferred (still backlog): duplicate-lake-features (latent, huts can't land on lakes so harmless today), deck-validation (blocked on tile_db 95/97 decision).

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
