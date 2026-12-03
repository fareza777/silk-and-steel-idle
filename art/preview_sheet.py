"""Composite renders onto the app backgrounds for review: python art/preview_sheet.py <dir> <out.png>"""
import pathlib
import sys

from PIL import Image

src = pathlib.Path(sys.argv[1])
files = sorted(src.glob("*.png"))
cell = 256
bgs = [(0xF4, 0xE9, 0xD2), (0x14, 0x11, 0x0E)]
sheet = Image.new("RGB", (cell * len(files), cell * len(bgs)))
for i, f in enumerate(files):
    im = Image.open(f).convert("RGBA").resize((cell, cell), Image.LANCZOS)
    for j, bg in enumerate(bgs):
        tile = Image.new("RGBA", (cell, cell), bg + (255,))
        tile.alpha_composite(im)
        sheet.paste(tile.convert("RGB"), (i * cell, j * cell))
sheet.save(sys.argv[2])
print("sheet", sys.argv[2], len(files))
