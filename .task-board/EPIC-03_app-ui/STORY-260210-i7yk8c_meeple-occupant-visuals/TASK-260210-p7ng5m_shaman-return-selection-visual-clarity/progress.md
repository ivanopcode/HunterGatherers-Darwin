## Status
done

## Assigned To
agent-shaman-visuals

## Created
2026-02-10T14:25:29Z

## Last Update
2026-02-10T16:54:39Z

## Blocked By
- TASK-260210-3ekog6

## Blocks
- TASK-260210-4lccfi

## Checklist
(empty)

## Notes
- Suppress feature-wide occupant replication during shaman selection to avoid duplicated markers across forests/river systems (`HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`).
- Anchor shaman return badges to `PieceOccupant.placement` (coordinate + connection) when available, with deterministic per-feature fallback when missing (`HunterGatherers-iOS/App/UI/GameBoard/Subviews/ShamanSelectionMenusOverlay.swift`).
