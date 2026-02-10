# Meeple action anchors rotation polish

## Description
During .meepleAction (piece placement), the staged/active tile can be rotated before committing. The interactive meeple/hut placement anchors should update instantly and never show stale state after rotation. This story tracks fixing post-rotation anchor flicker and exploring tasteful anchor animations during rotation.

## Scope
SwiftUI active-tile menus + anchor positioning: HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift, HunterGatherers-iOS/App/UI/GameBoard/GameBoardLogic.swift, and staged-tile rotation controls in HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift. No changes to core topology rules/scoring.

## Acceptance Criteria
- Placement anchors never render with a previous-rotation state (no flicker)
- Anchor state/availability updates deterministically across rapid rotations
- Anchor-rotation animation approach is documented/prototyped per child task
- All child tasks completed and app builds/tests pass
