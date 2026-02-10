## Status
done

## Assigned To
agent-occupant-render-tests

## Created
2026-02-10T14:26:00Z

## Last Update
2026-02-10T17:25:33Z

## Blocked By
- TASK-260210-3ekog6
- TASK-260210-p7ng5m

## Blocks
- (none)

## Checklist
(empty)

## Notes
Added hosted regression tests for occupant render selection selection (placement-only vs legacy feature-wide replication) and shaman return selection clarity (replication disabled when shaman selection active). Tests: HunterGatherers-iOS/Tests/OccupantRenderSelectionTests.swift. Selection logic extracted to HunterGatherers-iOS/App/UI/GameBoard/GameBoardOccupantRenderSelectionLogic.swift and used by GameBoardView.drawMeepleOccupants().
