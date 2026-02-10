# Task Dependencies Analysis

This document maps which tasks can be completed independently and which require sequential completion.

---

## Worktree Reference

Each independent flow has its own worktree. Initialize with:
```bash
cd <worktree-path>
# Strict rule: do not use `xcgen`’s `fetch` subcommand.
# Ensure `.packages` points at a copied `.packages-*` vendor directory.
xcgen TundraClans.xcodeprojless
```

| Worktree | Branch | Path | Tasks |
|----------|--------|------|-------|
| **HG-final-scoring** | `fix/final-scoring` | `../HG-final-scoring` | BUG-001 |
| **HG-river-topology** | `fix/river-topology` | `../HG-river-topology` | RESEARCH-001 → BUG-002 → BUG-008 |
| **HG-grassland-sync** | `fix/grassland-sync` | `../HG-grassland-sync` | RESEARCH-002 → BUG-003 |
| **HG-multiplayer-sync** | `fix/multiplayer-sync` | `../HG-multiplayer-sync` | BUG-009 → BUG-007 |
| **HG-camera-system** | `feat/camera-system` | `../HG-camera-system` | IMPR-001 → IMPR-002, 006, 007, 009 |
| **HG-turn-feedback** | `feat/turn-feedback` | `../HG-turn-feedback` | FEAT-001, FEAT-002 |
| **HG-game-persistence** | `feat/game-persistence` | `../HG-game-persistence` | FEAT-003, FEAT-004 |
| **HG-visual-polish** | `ui/visual-polish` | `../HG-visual-polish` | FEAT-005, IMPR-004, IMPR-005, BUG-005 |
| **HG-meeple-ux** | `fix/meeple-ux` | `../HG-meeple-ux` | BUG-006, IMPR-008, IMPR-003 |
| **HG-forest-scoring** | `fix/forest-scoring` | `../HG-forest-scoring` | BUG-004 |

---

## Worktree Details

### HG-final-scoring (`fix/final-scoring`)
**Priority:** Critical — blocks release

| Order | Task | Description |
|-------|------|-------------|
| 1 | [BUG-001](Done/BUG-001-final-scoring-not-working.md) | Final scoring not working |

**Key Files:**
- `GameLoopSaga.swift` — `startFinalScoring()`
- `FinalScorer.swift`

---

### HG-river-topology (`fix/river-topology`)
**Priority:** High — unblocks 2 bugs

| Order | Task | Description |
|-------|------|-------------|
| 1 | [RESEARCH-001](Done/RESEARCH-001-river-system-connectivity.md) | Investigate `systemID` unification |
| 2 | [BUG-002](Done/BUG-002-canoe-scoring-incorrect.md) | Fix canoe lake counting |
| 3 | [BUG-008](Done/BUG-008-hut-placement-indicators.md) | Fix hut indicator display |

**Key Files:**
- `TopologyManager.swift` — `unifySystemIDs()`
- `MenhirActionResolver.swift`
- `Feature.swift`

---

### HG-grassland-sync (`fix/grassland-sync`)
**Priority:** High

| Order | Task | Description |
|-------|------|-------------|
| 1 | [RESEARCH-002](Done/RESEARCH-002-grassland-visual-sync.md) | Investigate UI refresh mechanism |
| 2 | [BUG-003](Done/BUG-003-meadow-ownership-visual-desync.md) | Fix visual desync |

**Key Files:**
- `TopologyManager.swift` — Union-Find
- UI state observation layer

---

### HG-multiplayer-sync (`fix/multiplayer-sync`)
**Priority:** High

| Order | Task | Description |
|-------|------|-------------|
| 1 | [BUG-009](Done/BUG-009-multiplayer-reconnect.md) | Fix reconnect move delivery |
| 2 | [BUG-007](Done/BUG-007-force-resync-host.md) | Fix host resync |

**Key Files:**
- `MultiplayerEngine.swift`
- `MultiplayerSaga.swift`

---

### HG-camera-system (`feat/camera-system`)
**Priority:** Medium

| Order | Task | Description |
|-------|------|-------------|
| 1 | [IMPR-001](Done/IMPR-001-auto-zoom-toggle.md) | Add auto-zoom toggle (foundation) |
| 2+ | [IMPR-002](Done/IMPR-002-camera-follow-opponent.md) | Camera follow opponent |
| 2+ | [IMPR-006](Done/IMPR-006-hide-in-hand-tile-zoom.md) | Hide in-hand at high zoom |
| 2+ | [IMPR-007](Done/IMPR-007-disable-meeple-menu-zoom.md) | Disable menu at low zoom |
| 2+ | [IMPR-009](Done/IMPR-009-skip-auto-zoom-no-moves.md) | Skip zoom when no moves |

**Note:** Tasks 2+ can be done in parallel after IMPR-001 is complete.

**Key Files:**
- `GameBoardView.swift`
- `GameBoardCameraReturnLogic.swift`
- `DeckStackView.swift`

---

### HG-turn-feedback (`feat/turn-feedback`)
**Priority:** Medium — can be done in parallel

| Order | Task | Description |
|-------|------|-------------|
| 1 | [FEAT-001](Done/FEAT-001-turn-transition-signaling.md) | Haptics, sounds, notifications |
| 1 | [FEAT-002](Done/FEAT-002-last-move-summary.md) | Natural language move summary |

**Note:** Both tasks can be done in parallel — different subsystems.

**Key Files:**
- `GameLoopSaga.swift` — turn advancement hooks
- New: Feedback service, MoveDescription model

---

### HG-game-persistence (`feat/game-persistence`)
**Priority:** Medium — depends on multiplayer stability

| Order | Task | Description |
|-------|------|-------------|
| 1 | [FEAT-003](Done/FEAT-003-game-state-persistence.md) | Save/restore game state |
| 2 | [FEAT-004](Done/FEAT-004-undo-functionality.md) | Undo within turn |

**Note:** FEAT-003 multiplayer portion should wait for `fix/multiplayer-sync` to merge.

**Key Files:**
- `GameState.swift`
- `MultiplayerEngine.swift`
- New: Persistence service

---

### HG-visual-polish (`ui/visual-polish`)
**Priority:** Medium — fully independent

| Order | Task | Description |
|-------|------|-------------|
| any | [FEAT-005](Done/FEAT-005-light-dark-theme.md) | Light/dark theme |
| any | [IMPR-004](Done/IMPR-004-meeple-count-display.md) | Always show meeple count |
| any | [IMPR-005](Done/IMPR-005-feature-indicators-overlap.md) | Fix indicator positioning |
| any | [BUG-005](Done/BUG-005-eaten-animals-not-marked.md) | Visual marking for eaten animals |

**Note:** All tasks are independent, can be done in any order.

**Key Files:**
- UI views (styling)
- `tile_db.json` (visual anchors)
- Score display components

---

### HG-meeple-ux (`fix/meeple-ux`)
**Priority:** Medium — mostly independent

| Order | Task | Description |
|-------|------|-------------|
| any | [BUG-006](Done/BUG-006-shaman-meeple-return-ux.md) | Shaman selection UX |
| any | [IMPR-008](Done/IMPR-008-smart-slot-filtering.md) | Filter slots by inventory |
| any | [IMPR-003](Done/IMPR-003-in-hand-tile-grid-alignment.md) | In-hand tile positioning |

**Note:** Minimal overlap between tasks.

**Key Files:**
- Bottom sheet / tile interaction UI
- `GameLoopSaga.swift` — `buildMeeplePlacementOptions()`
- `DeckStackView.swift`

---

### HG-forest-scoring (`fix/forest-scoring`)
**Priority:** High

| Order | Task | Description |
|-------|------|-------------|
| 1 | [BUG-004](Done/BUG-004-forest-scoring-mushrooms.md) | Fix mushroom scoring |

**Key Files:**
- `FeatureScorer.swift`
- `tile_db.json` (mushroom data)

---

## Fully Independent Tasks (Zero Conflict Risk)

These tasks can be safely worked on in any worktree without coordination:

| Task | Worktree | Reason |
|------|----------|--------|
| FEAT-005 | HG-visual-polish | Pure UI styling |
| FEAT-002 | HG-turn-feedback | New model + UI |
| IMPR-004 | HG-visual-polish | Reads state, adds UI |
| IMPR-005 | HG-visual-polish | Only `tile_db.json` |
| BUG-005 | HG-visual-polish | Adds visual state only |
| BUG-006 | HG-meeple-ux | Isolated interaction |

---

## Dependency Clusters

### Cluster A: River System Topology (Sequential)

**Worktree:** `HG-river-topology`

```
RESEARCH-001 (River System Connectivity)
    │
    ├──► BUG-002 (Canoe Scoring)
    │
    └──► BUG-008 (Hut Placement Indicators)
```

**Why sequential:** Both bugs likely stem from the same `systemID` unification issue.

---

### Cluster B: Scoring Logic

**Worktrees:** `HG-final-scoring`, `HG-forest-scoring`

```
BUG-001 (Final Scoring) ◄──── CRITICAL

BUG-004 (Forest Scoring) ◄──── Independent
```

**Note:** Different scorers (`FinalScorer` vs `FeatureScorer`), can parallelize.

---

### Cluster C: Grassland Visual (Sequential)

**Worktree:** `HG-grassland-sync`

```
RESEARCH-002 (Grassland Visual Sync)
    │
    └──► BUG-003 (Meadow Ownership Desync)
```

---

### Cluster D: Camera & Zoom

**Worktree:** `HG-camera-system`

```
IMPR-001 (Auto-Zoom Toggle) ◄──── Foundation
    │
    ├──► IMPR-002 (Camera Follow Opponent)
    ├──► IMPR-006 (Hide In-Hand at Zoom)
    ├──► IMPR-007 (Disable Menu at Zoom)
    └──► IMPR-009 (Skip Auto-Zoom No Moves)
```

---

### Cluster E: Multiplayer Stability (Sequential)

**Worktree:** `HG-multiplayer-sync`

```
BUG-009 (Reconnect Move Delivery)
    │
    └──► BUG-007 (Force Resync Host)
```

**Note:** `HG-game-persistence` should wait for this to merge before implementing multiplayer persistence.

---

## Recommended Parallel Execution

### Maximum Parallelism (10 worktrees)

All worktrees can be worked on simultaneously:

| Worktree | Priority | Can Start Now |
|----------|----------|---------------|
| HG-final-scoring | Critical | ✅ |
| HG-river-topology | High | ✅ |
| HG-grassland-sync | High | ✅ |
| HG-forest-scoring | High | ✅ |
| HG-multiplayer-sync | High | ✅ |
| HG-camera-system | Medium | ✅ |
| HG-turn-feedback | Medium | ✅ |
| HG-visual-polish | Medium | ✅ |
| HG-meeple-ux | Medium | ✅ |
| HG-game-persistence | Medium | ⚠️ Wait for multiplayer-sync |

---

## Merge Order Recommendation

1. `fix/final-scoring` → `codex_new` (critical)
2. `fix/river-topology` → `codex_new`
3. `fix/grassland-sync` → `codex_new`
4. `fix/forest-scoring` → `codex_new`
5. `fix/multiplayer-sync` → `codex_new`
6. `feat/game-persistence` → `codex_new` (after #5)
7. `feat/camera-system` → `codex_new`
8. `feat/turn-feedback` → `codex_new`
9. `ui/visual-polish` → `codex_new`
10. `fix/meeple-ux` → `codex_new`

---

## Conflict Risk Matrix

| High Risk (same files) | Worktrees |
|------------------------|-----------|
| `TopologyManager.swift` | river-topology, grassland-sync |
| `GameLoopSaga.swift` | final-scoring, game-persistence |
| `GameBoardView.swift` | camera-system |
| `MultiplayerEngine.swift` | multiplayer-sync, game-persistence |

| Low Risk (isolated) | Worktrees |
|---------------------|-----------|
| UI styling only | visual-polish |
| New models/UI | turn-feedback |
| `tile_db.json` only | visual-polish (IMPR-005) |
| Bottom sheet | meeple-ux |

---

## Quick Reference Commands

```bash
# List all worktrees
git worktree list

# Switch to a worktree
cd ../HG-final-scoring

# Initialize worktree for development
# Strict rule: do not use `xcgen`’s `fetch` subcommand.
# Ensure `.packages` points at a copied `.packages-*` vendor directory.
xcgen TundraClans.xcodeprojless

# Remove a worktree after merging
git worktree remove ../HG-final-scoring
```

---

## Change Log

| Date | Changes |
|------|---------|
| 2026-01-30 | Initial analysis |
| 2026-01-30 | Added worktrees for all independent flows |
