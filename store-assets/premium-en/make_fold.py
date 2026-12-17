from PIL import Image
src = Image.open("phone-screenshots/05-chart-16-realms.png").convert("RGB")
# background fill colour from the screenshot corners
bg = src.getpixel((4, 4))

def fit(img, w, h, out):
    # scale to cover, then centre-crop
    sw, sh = img.size
    s = max(w / sw, h / sh)
    nw, nh = int(round(sw * s)), int(round(sh * s))
    r = img.resize((nw, nh), Image.LANCZOS)
    left = (nw - w) // 2
    top = (nh - h) // 2
    r.crop((left, top, left + w, top + h)).save(out, "PNG")
    print(out, Image.open(out).size)

fit(src, 2048, 2048, "fold-1x1.png")
fit(src, 2048, 1536, "fold-4x3.png")
fit(src, 1200, 1920, "fold-10x16.png")
