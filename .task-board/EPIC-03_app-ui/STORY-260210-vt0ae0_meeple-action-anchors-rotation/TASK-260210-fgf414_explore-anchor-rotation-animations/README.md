# Explore meeple anchor rotation animations

## Description
When rotating the staged tile during .meepleAction, placement anchors jump to new positions and may change state. Explore lightweight animations (e.g., quick shrink/fade then re-expand, crossfade, spring scale) to make the transition feel intentional without adding latency or visual noise.

## Scope
UI-only spike in HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift (and any small supporting helpers). Ensure any proposed animation respects Reduce Motion and does not reintroduce anchor flicker/perf issues.

## Acceptance Criteria
- Document 2–3 candidate animation treatments with pros/cons (clarity, performance, Reduce Motion)
- Prototype at least one option behind a debug flag or in a small branchable diff
- Recommend a default approach (or split into a follow-up implementation task)
