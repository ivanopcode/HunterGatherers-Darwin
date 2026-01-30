# Tundra Clans — Backlog Index

This document indexes all tracked bugs, features, improvements, and research tasks.

Each item has its own dedicated file with full details.

**See also:** [TASK-DEPENDENCIES.md](TASK-DEPENDENCIES.md) for worktree details and execution order.

---

## Legend

| Priority | Meaning |
|----------|---------|
| Critical | Blocks core gameplay, must fix before release |
| High | Significant impact on user experience |
| Medium | Quality of life improvement |
| Low | Nice to have, polish |

| Type | Prefix |
|------|--------|
| Bug | BUG- |
| Feature | FEAT- |
| Improvement | IMPR- |
| Research | RESEARCH- |

---

## Worktrees

| Worktree | Branch | Tasks |
|----------|--------|-------|
| `HG-final-scoring` | `fix/final-scoring` | BUG-001 |
| `HG-river-topology` | `fix/river-topology` | RESEARCH-001, BUG-002, BUG-008 |
| `HG-grassland-sync` | `fix/grassland-sync` | RESEARCH-002, BUG-003 |
| `HG-multiplayer-sync` | `fix/multiplayer-sync` | BUG-009, BUG-007 |
| `HG-forest-scoring` | `fix/forest-scoring` | BUG-004 |
| `HG-camera-system` | `feat/camera-system` | IMPR-001, 002, 006, 007, 009 |
| `HG-turn-feedback` | `feat/turn-feedback` | FEAT-001, FEAT-002 |
| `HG-game-persistence` | `feat/game-persistence` | FEAT-003, FEAT-004 |
| `HG-visual-polish` | `ui/visual-polish` | FEAT-005, IMPR-004, IMPR-005, BUG-005 |
| `HG-meeple-ux` | `fix/meeple-ux` | BUG-006, IMPR-008, IMPR-003 |

---

## Critical

| ID | Title | Worktree | Status |
|----|-------|----------|--------|
| [BUG-001](Done/BUG-001-final-scoring-not-working.md) | Final Scoring Not Working | `HG-final-scoring` | Complete |
| [BUG-002](Done/BUG-002-canoe-scoring-incorrect.md) | Canoe (Logboat) Scoring Incorrect | `HG-river-topology` | Complete |

---

## High Priority

| ID | Title | Worktree | Status |
|----|-------|----------|--------|
| [RESEARCH-001](Done/RESEARCH-001-river-system-connectivity.md) | River System Connectivity | `HG-river-topology` | Complete |
| [BUG-003](Done/BUG-003-meadow-ownership-visual-desync.md) | Meadow Ownership Visual Desync | `HG-grassland-sync` | Complete |
| [BUG-004](Done/BUG-004-forest-scoring-mushrooms.md) | Forest Scoring With Mushrooms | `HG-forest-scoring` | Complete |
| [BUG-005](Done/BUG-005-eaten-animals-not-marked.md) | Eaten Animals Not Visually Marked | `HG-visual-polish` | Complete |
| [BUG-006](Done/BUG-006-shaman-meeple-return-ux.md) | Shaman Meeple Return UX Broken | `HG-meeple-ux` | Complete |
| [BUG-007](Done/BUG-007-force-resync-host.md) | Force Resync Not Working for Host | `HG-multiplayer-sync` | Complete |
| [BUG-008](Done/BUG-008-hut-placement-indicators.md) | Hut Placement Shows Segment-Only Indicators | `HG-river-topology` | Complete |
| [BUG-009](Done/BUG-009-multiplayer-reconnect.md) | Multiplayer Move Delivery After Reconnect | `HG-multiplayer-sync` | Complete |
| [RESEARCH-002](Done/RESEARCH-002-grassland-visual-sync.md) | Grassland Visual Sync | `HG-grassland-sync` | Complete |

---

## Medium Priority

| ID | Title | Worktree | Status |
|----|-------|----------|--------|
| [FEAT-001](Done/FEAT-001-turn-transition-signaling.md) | Turn Transition Signaling | `HG-turn-feedback` | Complete |
| [FEAT-002](Done/FEAT-002-last-move-summary.md) | Last Move Summary Notification | `HG-turn-feedback` | Complete |
| [FEAT-003](Done/FEAT-003-game-state-persistence.md) | Game State Persistence | `HG-game-persistence` | Complete |
| [FEAT-004](Done/FEAT-004-undo-functionality.md) | Undo Functionality | `HG-game-persistence` | Complete |
| [IMPR-001](Done/IMPR-001-auto-zoom-toggle.md) | Auto-Zoom Toggle in Settings | `HG-camera-system` | Complete |
| [IMPR-002](Done/IMPR-002-camera-follow-opponent.md) | Camera Follow for Opponent Moves | `HG-camera-system` | Complete |
| [IMPR-003](Done/IMPR-003-in-hand-tile-grid-alignment.md) | In-Hand Tile Grid Alignment | `HG-meeple-ux` | Complete |
| [IMPR-004](Done/IMPR-004-meeple-count-display.md) | Always Show Available Meeple Count | `HG-visual-polish` | Complete |
| [IMPR-005](Done/IMPR-005-feature-indicators-overlap.md) | Feature Indicators Should Not Overlap | `HG-visual-polish` | Complete |
| [IMPR-006](Done/IMPR-006-hide-in-hand-tile-zoom.md) | Hide In-Hand Tile at High Zoom | `HG-camera-system` | Complete |
| [IMPR-007](Done/IMPR-007-disable-meeple-menu-zoom.md) | Disable Meeple Menu at Extreme Zoom Out | `HG-camera-system` | Complete |
| [IMPR-008](Done/IMPR-008-smart-slot-filtering.md) | Smart Slot Filtering Based on Inventory | `HG-meeple-ux` | Complete |
| [IMPR-009](Done/IMPR-009-skip-auto-zoom-no-moves.md) | Skip Auto-Zoom When No Valid Moves | `HG-camera-system` | Complete |

---

## Low Priority

| ID | Title | Worktree | Status |
|----|-------|----------|--------|
| [FEAT-005](Done/FEAT-005-light-dark-theme.md) | Light/Dark Theme Support | `HG-visual-polish` | Complete |

---

## Completed

_Move items here when fixed, with commit reference._

---

## Statistics

| Category | Open | Completed |
|----------|------|-----------|
| Bugs | 0 | 9 |
| Features | 0 | 5 |
| Improvements | 0 | 9 |
| Research | 0 | 2 |
| **Total** | **0** | **25** |

---

## Change Log

| Date | Changes |
|------|---------|
| 2026-01-30 | Initial backlog created; split into individual files |
| 2026-01-30 | Created 10 worktrees for independent flows |
