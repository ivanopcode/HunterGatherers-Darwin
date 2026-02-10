# Add tests for occupant render selection

## Description
Add regression tests for occupant rendering selection logic (placement-only vs debug feature-wide replication) and shaman selection clarity rules.

## Scope
Prefer pure helper/unit tests (Swift Testing) for the logic that decides which tile/anchor to render an occupant on. Use hosted app tests only if needed.

## Acceptance Criteria
- Tests cover default mode: occupant is rendered only on its placement coordinate.
- Tests cover debug mode: legacy feature-wide replication can be enabled explicitly.
- Tests cover shaman immediate-action rule: no feature-wide replication for forest/river system during return selection.
- Tests are deterministic and do not require rendering a Canvas to pixel output.
