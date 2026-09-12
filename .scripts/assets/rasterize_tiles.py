#!/usr/bin/env python3
"""Generate the Raster comparison skin from the authoritative illustrated SVGs.

Requires rsvg-convert (Homebrew librsvg). Run from any working directory.
Outputs three discrete pixel sizes to TILES_RASTER in the app asset catalog.
"""
import json
from pathlib import Path
import shutil
import subprocess
import tempfile


def main():
    converter = shutil.which("rsvg-convert")
    if converter is None:
        raise SystemExit("Missing rsvg-convert; install with: brew install librsvg")
    root = Path(__file__).resolve().parents[2]
    catalog = root / "HunterGatherers-iOS/App/Assets/Assets.xcassets"
    sources = sorted((catalog / "TILES_ILLUSTRATED").glob("*.imageset/*.svg"))
    ids = {tile["id"] for tile in json.loads((root / "Specs/tile_db_new.json").read_text())["tiles"]}
    if {source.stem for source in sources} != ids or len(sources) != len(ids):
        raise SystemExit("Illustrated SVG coverage does not match tile_db_new.json")
    destination = catalog / "TILES_RASTER"
    scratch_root = root / ".temp/rasterize-tiles"
    scratch_root.mkdir(parents=True, exist_ok=True)
    destination.mkdir(exist_ok=True)
    (destination / "Contents.json").write_text(json.dumps({
        "info": {"author": "xcode", "version": 1},
        "properties": {"provides-namespace": True},
    }, indent=2) + "\n")
    for source in sources:
        for pixels in (384, 768, 1152):
            name = f"{source.stem}_{pixels}"
            imageset = destination / f"{name}.imageset"
            imageset.mkdir(exist_ok=True)
            # Replace each PNG only after conversion succeeds.
            with tempfile.TemporaryDirectory(dir=scratch_root) as scratch:
                png = Path(scratch) / f"{name}.png"
                subprocess.run([converter, "--width", str(pixels), "--height", str(pixels),
                                "--output", str(png), str(source)], check=True)
                shutil.copyfile(png, imageset / png.name)
            (imageset / "Contents.json").write_text(json.dumps({
                "images": [{"filename": f"{name}.png", "idiom": "universal"}],
                "info": {"author": "xcode", "version": 1},
                "properties": {"template-rendering-intent": "original"},
            }, indent=2) + "\n")
    print(f"Generated {len(sources) * 3} raster images from {len(sources)} SVGs")


if __name__ == "__main__":
    main()
