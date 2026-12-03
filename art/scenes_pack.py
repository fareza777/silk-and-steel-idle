"""Pack rendered scene frames into looping animated WebP: python art/scenes_pack.py [ids]"""
import pathlib
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "art" / "out" / "scenes"
DST = ROOT / "assets" / "scenes"
DST.mkdir(parents=True, exist_ok=True)
ids = sys.argv[1].split(",") if len(sys.argv) > 1 else [p.name for p in SRC.iterdir() if p.is_dir()]
for sid in ids:
    frames = [Image.open(f).convert("RGB") for f in sorted((SRC / sid).glob("*.png"))]
    if not frames:
        continue
    out = DST / f"{sid}.webp"
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=1000 // 16, loop=0, quality=72, method=4)
    print(sid, len(frames), f"{out.stat().st_size / 1024:.0f} KB")
