"""Pack the baked UI kit into assets/ui (WebP) and print the 9-slice table."""
import json
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "art" / "out" / "ui"
DST = ROOT / "assets" / "ui"
DST.mkdir(parents=True, exist_ok=True)
for png in sorted(SRC.glob("*.png")):
    im = Image.open(png)
    if png.stem.startswith("bg_") or png.stem == "drawer":
        im.convert("RGB").save(DST / f"{png.stem}.webp", "WEBP", quality=82, method=4)
    else:
        im.convert("RGBA").save(DST / f"{png.stem}.webp", "WEBP", quality=92, method=4)
    print(png.stem, im.size)
print(json.load(open(SRC / "ui_kit.json")))
