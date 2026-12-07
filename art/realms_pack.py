"""Realm and wonder renders -> app WebP: python art/realms_pack.py"""
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[1]
for kind, size in (("realms", 256), ("wonders", 256)):
    src, dst = ROOT / "art" / "out" / kind, ROOT / "assets" / kind
    if not src.exists():
        continue
    dst.mkdir(parents=True, exist_ok=True)
    for f in sorted(src.glob("*.png")):
        if f.name.startswith("_"):
            continue
        im = Image.open(f).convert("RGBA")
        im = im.crop(im.getbbox()) if im.getbbox() else im
        im.thumbnail((size, size), Image.LANCZOS)
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        canvas.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2))
        canvas.save(dst / f"{f.stem}.webp", quality=82, method=6)
    print(kind, len(list(dst.glob("*.webp"))), "files",
          f"{sum(p.stat().st_size for p in dst.glob('*.webp')) / 1024:.0f} KB")
