"""Contact sheet: python art/contact.py out.png cols key1 key2 ...  (keys under art/out/icons)"""
import sys

from PIL import Image

out, cols, keys = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
cell = 160
rows = (len(keys) + cols - 1) // cols
sheet = Image.new("RGB", (cols * cell, rows * cell), (0xF4, 0xE9, 0xD2))
for i, k in enumerate(keys):
    im = Image.open(f"art/out/icons/{k}.png").convert("RGBA").resize((cell, cell), Image.LANCZOS)
    tile = Image.new("RGBA", (cell, cell), (0xF4, 0xE9, 0xD2, 255) if (i // cols) % 2 == 0 else (0xE8, 0xD7, 0xB4, 255))
    tile.alpha_composite(im)
    sheet.paste(tile.convert("RGB"), ((i % cols) * cell, (i // cols) * cell))
sheet.save(out)
