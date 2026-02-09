#!/usr/bin/env python3
"""
Update `visual_anchors` in tile YAML specs.

Goals:
- Keep anchors clearly inside their intended features (not on edges).
- Avoid center placement for non-lake features on `has_lake` tiles when the
  computed anchor would land near the lake center (common on "ring" grassland).

This script edits YAML files in-place, preserving formatting/comments by doing
targeted regex replacements on the `visual_anchors` lines.
"""

from __future__ import annotations

import argparse
import dataclasses
import math
import re
import sys
from pathlib import Path

import yaml


SLOT_POS = {
    "N_LEFT": (0.2, 0.05),
    "N_CENTER": (0.5, 0.05),
    "N_RIGHT": (0.8, 0.05),
    "E_LEFT": (0.95, 0.2),
    "E_CENTER": (0.95, 0.5),
    "E_RIGHT": (0.95, 0.8),
    "S_RIGHT": (0.2, 0.95),
    "S_CENTER": (0.5, 0.95),
    "S_LEFT": (0.8, 0.95),
    "W_RIGHT": (0.05, 0.2),
    "W_CENTER": (0.05, 0.5),
    "W_LEFT": (0.05, 0.8),
    "CENTER": (0.5, 0.5),
}


@dataclasses.dataclass(frozen=True)
class Anchor:
    feature_id: int
    x: float
    y: float


def _is_near_center(x: float, y: float, threshold: float) -> bool:
    return abs(x - 0.5) < threshold and abs(y - 0.5) < threshold


def _pulled_point(x: float, y: float, pull: float) -> tuple[float, float]:
    return (0.5 + (x - 0.5) * pull, 0.5 + (y - 0.5) * pull)


def _mean_point(points: list[tuple[float, float]]) -> tuple[float, float]:
    if not points:
        return (0.5, 0.5)
    avg_x = sum(x for x, _ in points) / len(points)
    avg_y = sum(y for _, y in points) / len(points)
    return (avg_x, avg_y)


def _dist2(a: tuple[float, float], b: tuple[float, float]) -> float:
    return (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2


def compute_anchor(
    *,
    connects: list[str],
    previous: Anchor | None,
    pull: float,
    has_lake: bool,
    feature_type: str,
    near_center_threshold: float,
) -> tuple[float, float]:
    points = [SLOT_POS[s] for s in connects if s in SLOT_POS]
    avg_x, avg_y = _mean_point(points)
    x, y = _pulled_point(avg_x, avg_y, pull)

    # Lake tiles can have "ring" features whose average lands at center, which is visually wrong
    # (the center is occupied by the lake art). Pick an off-center anchor using a representative slot.
    if has_lake and feature_type != "LAKE" and _is_near_center(x, y, near_center_threshold):
        candidates: list[tuple[str, float, float]] = []
        for slot in connects:
            if slot not in SLOT_POS:
                continue
            cx, cy = _pulled_point(*SLOT_POS[slot], pull)
            candidates.append((slot, cx, cy))

        if not candidates:
            return (x, y)

        prev_point = (previous.x, previous.y) if previous else None
        if prev_point and not _is_near_center(prev_point[0], prev_point[1], near_center_threshold):
            candidates.sort(key=lambda c: (_dist2((c[1], c[2]), prev_point), c[0]))
            return (candidates[0][1], candidates[0][2])

        # Otherwise: choose the farthest-from-center candidate, stable by slot name.
        candidates.sort(key=lambda c: (-_dist2((c[1], c[2]), (0.5, 0.5)), c[0]))
        return (candidates[0][1], candidates[0][2])

    return (x, y)


ANCHOR_LINE_RE = re.compile(
    r"^(\s*-\s*\{\s*id:\s*)(?P<id>\d+)(\s*,\s*x:\s*)(?P<x>-?\d+(?:\.\d+)?)(\s*,\s*y:\s*)(?P<y>-?\d+(?:\.\d+)?)(\s*\}.*)$"
)


def update_file(path: Path, *, pull: float, near_center_threshold: float, dry_run: bool) -> int:
    raw = path.read_text(encoding="utf-8")
    data = yaml.safe_load(raw)
    if not data or "visual_anchors" not in data or "features" not in data:
        return 0

    tile_id = data.get("id", path.name)
    has_lake = bool(data.get("has_lake", False))

    features_by_id: dict[int, dict] = {}
    for feature in data.get("features", []):
        try:
            features_by_id[int(feature["id"])] = feature
        except Exception:
            continue

    previous_by_id: dict[int, Anchor] = {}
    for anchor in data.get("visual_anchors", []) or []:
        try:
            previous_by_id[int(anchor["id"])] = Anchor(
                feature_id=int(anchor["id"]),
                x=float(anchor["x"]),
                y=float(anchor["y"]),
            )
        except Exception:
            continue

    updated_by_id: dict[int, tuple[float, float]] = {}
    for feature_id, previous in previous_by_id.items():
        feature = features_by_id.get(feature_id)
        if not feature:
            continue
        connects = feature.get("connects") or []
        if isinstance(connects, str):
            connects = [connects]
        feature_type = str(feature.get("type", "UNKNOWN"))

        new_x, new_y = compute_anchor(
            connects=list(connects),
            previous=previous,
            pull=pull,
            has_lake=has_lake,
            feature_type=feature_type,
            near_center_threshold=near_center_threshold,
        )
        new_x = float(f"{new_x:.2f}")
        new_y = float(f"{new_y:.2f}")
        updated_by_id[feature_id] = (new_x, new_y)

    if not updated_by_id:
        return 0

    lines = raw.splitlines(keepends=True)
    changed = 0
    in_visual_anchors = False
    for idx, line in enumerate(lines):
        if line.startswith("visual_anchors:"):
            in_visual_anchors = True
            continue
        if in_visual_anchors:
            # End of block once we hit a non-indented top-level key.
            if line and not line.startswith(" "):
                in_visual_anchors = False
                continue
            match = ANCHOR_LINE_RE.match(line.rstrip("\n"))
            if not match:
                continue
            feature_id = int(match.group("id"))
            if feature_id not in updated_by_id:
                continue
            new_x, new_y = updated_by_id[feature_id]
            replacement = (
                f"{match.group(1)}{feature_id}"
                f"{match.group(3)}{new_x:.2f}"
                f"{match.group(5)}{new_y:.2f}"
                f"{match.group(7)}\n"
            )
            if replacement != line:
                lines[idx] = replacement
                changed += 1

    if changed and not dry_run:
        path.write_text("".join(lines), encoding="utf-8")

    if changed:
        print(f"{tile_id}: updated {changed} anchor(s) in {path}")

    return changed


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--tiles-dir", default=".", help="Directory containing *.yaml tile specs")
    parser.add_argument("--pull", type=float, default=0.7, help="Pull factor toward center (match GameBoardLogic)")
    parser.add_argument(
        "--near-center-threshold",
        type=float,
        default=0.14,
        help="Threshold for treating an anchor as 'near center'",
    )
    parser.add_argument("--dry-run", action="store_true", help="Print changes without writing files")
    args = parser.parse_args()

    tiles_dir = Path(args.tiles_dir).resolve()
    yaml_paths = sorted(tiles_dir.glob("*.yaml"))
    if not yaml_paths:
        print(f"No YAML files found in {tiles_dir}", file=sys.stderr)
        return 2

    total_changed_lines = 0
    for path in yaml_paths:
        try:
            total_changed_lines += update_file(
                path,
                pull=float(args.pull),
                near_center_threshold=float(args.near_center_threshold),
                dry_run=bool(args.dry_run),
            )
        except Exception as exc:
            print(f"Error updating {path}: {exc}", file=sys.stderr)
            return 1

    print(f"Done. Updated {total_changed_lines} anchor line(s).{' (dry-run)' if args.dry_run else ''}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

