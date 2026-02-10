# in-hand tile controls detach from card at extreme zoom

## Description
At very high board zoom, the bottom controls for the non-committed in-hand tile can drift outside the tile card edges and appear detached while panning. This breaks spatial consistency between the tile and its controls.

## Scope
GameBoard tile-control anchor and clamping logic for non-committed in-hand tile controls (rotate/confirm/pass/undo) under extreme zoom + pan conditions in GameBoard UI.

## Acceptance Criteria
- Repro is fixed: after zooming in very close and panning, in-hand tile controls stay anchored to the tile card instead of offsetting outside its edges.
- Controls follow the same transform as the tile; they do not get independently clamped in a way that detaches them from the card.
- If the tile moves off-screen due to pan/zoom, controls move off-screen with it and remain attached to the tile.
- Add or adjust regression coverage for tile-control placement at extreme zoom and edge-of-screen positions.
