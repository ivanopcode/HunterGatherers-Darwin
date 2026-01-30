# Eliminate auto-zoom stutter

## Description
Draft: иногда наблюдается лаг/глитч во время авто-зума.

Symptom: during auto-zoom (camera animation driven by `CADisplayLink`), the zoom briefly “pauses” for a moment and then continues. Suspected cause: a main-thread stall during render/layout, potentially triggered by feature identifiers/pictograms and other overlays.

Goal: identify the root cause and make zoom-in smooth with no noticeable pauses.

## Scope
- Camera animation loop: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (`animateCamera` + display-link plumbing)
- Rendering hot spots: `Canvas` drawing path in `GameBoardView` + overlays (`GameBoardDebugRenderer`, `MeepleActionMenusOverlay`, `currentTilePreviewOverlayView`)
- Add profiling/instrumentation (e.g. `os_signpost`) to isolate the stall source.

Out of scope: changing game rules/scoring.

## Acceptance Criteria
- Reproduction path documented in task notes (exact steps and required settings, e.g. overlay mode).
- Time Profiler / Instruments run identifies a concrete stall cause (specific call stack) during the stutter frame(s).
- A targeted fix removes the visible pause during repeated auto-zoom sequences (opponent follow and/or local placement) on at least one simulator + one physical device.
- Any introduced instrumentation is removed or gated behind `#if DEBUG`.
- Relevant tests/builds still pass (`xcodebuild test` or `swift test` for affected modules).
