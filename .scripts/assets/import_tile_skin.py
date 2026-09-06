#!/usr/bin/env python3
"""Import a folder of tile SVGs as an Xcode asset-catalog namespace group (one tile skin).

Strips trailing "(n)" download suffixes so imageset names match tile definition IDs,
and writes Contents.json in Xcode's exact formatting so the catalog stays diff-clean.

    .scripts/assets/import_tile_skin.py <src-svg-dir> <Assets.xcassets/NAMESPACE>
"""
import json, re, shutil, sys
from pathlib import Path

src = Path(sys.argv[1])
dst = Path(sys.argv[2])

GROUP_CONTENTS = {
    "info": {"author": "xcode", "version": 1},
    "properties": {"provides-namespace": True},
}

def imageset_contents(filename: str) -> dict:
    return {
        "images": [{"filename": filename, "idiom": "universal"}],
        "info": {"author": "xcode", "version": 1},
        "properties": {
            "preserves-vector-representation": True,
            "template-rendering-intent": "original",
        },
    }

def write_json(path: Path, payload: dict) -> None:
    # Match Xcode's formatting: 2-space indent, space before colon, trailing newline.
    text = json.dumps(payload, indent=2, ensure_ascii=False)
    text = re.sub(r'^(\s*)"([^"]+)": ', r'\1"\2" : ', text, flags=re.M)
    path.write_text(text + "\n", encoding="utf-8")

SUFFIX = re.compile(r"\(\d+\)$")

dst.mkdir(parents=True, exist_ok=True)
write_json(dst / "Contents.json", GROUP_CONTENTS)

seen: dict[str, str] = {}
renamed = []
for svg in sorted(src.glob("*.svg")):
    clean = SUFFIX.sub("", svg.stem)
    if clean != svg.stem:
        renamed.append((svg.name, clean + ".svg"))
    if clean in seen:
        sys.exit(f"collision: {svg.name} and {seen[clean]} both map to {clean}")
    seen[clean] = svg.name

    imageset = dst / f"{clean}.imageset"
    imageset.mkdir(exist_ok=True)
    shutil.copy2(svg, imageset / f"{clean}.svg")
    write_json(imageset / "Contents.json", imageset_contents(f"{clean}.svg"))

print(f"imagesets: {len(seen)}")
print(f"renamed:   {len(renamed)}")
for old, new in renamed:
    print(f"  {old}  ->  {new}")
