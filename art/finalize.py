"""Turn renders into shipped assets.

python art/finalize.py            -> assets/icons/*.webp, skill medallions, brand + launcher icons
"""
import json
import pathlib

from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "art" / "out"
ICONS = ROOT / "assets" / "icons"
ICON_PX = 192

SKILL_ICON = {
    "highland_mining": "raw_highland_mining_12", "desert_quarrying": "raw_desert_quarrying_17", "forestry": "raw_forestry_10",
    "silk_farming": "raw_silk_farming_18", "spice_foraging": "raw_spice_foraging_18", "fishing": "raw_fishing_06",
    "husbandry": "raw_husbandry_17", "crucible_steel": "bar_5", "glassblowing": "glass_5", "dyeing": "dye_4",
    "papermaking": "ink_3", "oil_distillation": "oil_3", "tanning": "leather_4", "timber_seasoning": "plank_4",
    "bladesmithing": "kilij_6", "armorsmithing": "chichak_5", "bowyery": "arrows_5", "weaving": "brocade_4",
    "pottery": "vase_5", "wagon_engineering": "wheel_4", "precision_instruments": "astrolabe_5",
    "masonry": "wall_section_4", "hydraulics": "noria_3", "siege_engineering": "pulley_4", "apothecary": "tincture_4",
    "road_building": "bridge_span_3", "mill_automation": "windmill_4", "metallurgy_lab": "fittings_5",
    "trawling": "raw_trawling_17", "shipbuilding": "baghlah_hull_4", "sailmaking": "lateen_rigging_4",
    "navigation": "kamal_4", "drydock": "timber_patches_4", "naval_convoy": "trading_dhow_5",
    "caravan_logistics": "covered_wagon_4", "cartography": "chart_5", "market_economics": "silk_bolt_5",
    "caravanserai_management": "watchtower_2", "guild_archives": "paper_6", "salvage": "loot_scrap_4",
    "taxation": "ledger_5", "vanguard": "round_shield_5", "bladework": "scimitar_6", "polearms": "halberd_5",
    "archery": "composite_bow_6", "siege_artillery": "ballista_mount_5", "naval_broadside": "swivel_crossbow_4",
    "grand_command": "command_standard_5",
}


def feather(img, margin=.14):
    """Fade alpha towards the frame so baked shadows never end in a hard edge."""
    import numpy as np
    a = np.asarray(img.convert("RGBA")).astype(np.float32)
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    d = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) / (margin * min(w, h))
    a[..., 3] *= np.clip(d, 0, 1) ** 1.5
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def save_webp(img, path, px=ICON_PX):
    img = feather(img)
    bbox = img.getbbox()
    if bbox:  # trim empty margins, keep it square and centred
        img = img.crop(bbox)
        side = max(img.size)
        sq = Image.new("RGBA", (side, side))
        sq.paste(img, ((side - img.width) // 2, (side - img.height) // 2))
        img = sq.resize((int(px * .92), int(px * .92)), Image.LANCZOS)
        canvas = Image.new("RGBA", (px, px))
        canvas.paste(img, ((px - img.width) // 2, (px - img.height) // 2))
        img = canvas
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, "WEBP", quality=84, method=4)


def medallion(icon, px=ICON_PX):
    s = px * 4
    m = Image.new("RGBA", (s, s))
    d = ImageDraw.Draw(m)
    d.ellipse((6, 6, s - 6, s - 6), fill=(126, 90, 31, 255))
    d.ellipse((s * .03, s * .03, s * .97, s * .97), fill=(214, 168, 78, 255))
    d.ellipse((s * .085, s * .085, s * .915, s * .915), fill=(126, 90, 31, 255))
    d.ellipse((s * .1, s * .1, s * .9, s * .9), fill=(236, 222, 190, 255))
    glow = Image.new("RGBA", (s, s))
    ImageDraw.Draw(glow).ellipse((s * .18, s * .12, s * .82, s * .6), fill=(255, 255, 255, 40))
    m.alpha_composite(glow.filter(ImageFilter.GaussianBlur(s * .05)))
    ic = feather(icon)
    if ic.getbbox():
        ic = ic.crop(ic.getbbox())
    k = s * .64 / max(ic.size)
    ic = ic.resize((int(ic.width * k), int(ic.height * k)), Image.LANCZOS)
    layer = Image.new("RGBA", (s, s))
    layer.alpha_composite(ic, ((s - ic.width) // 2, (s - ic.height) // 2))
    disc = Image.new("L", (s, s))
    ImageDraw.Draw(disc).ellipse((s * .1, s * .1, s * .9, s * .9), fill=255)
    layer.putalpha(Image.composite(layer.getchannel("A"), Image.new("L", (s, s)), disc))
    m.alpha_composite(layer)
    return m.resize((px, px), Image.LANCZOS)


def launcher(emblem):
    res = ROOT / "android" / "app" / "src" / "main" / "res"
    legacy = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for dpi, px in legacy.items():
        bg = Image.new("RGBA", (px * 4, px * 4))
        ImageDraw.Draw(bg).rounded_rectangle((0, 0, px * 4 - 1, px * 4 - 1), radius=px * .9, fill=(59, 37, 22, 255))
        e = emblem.resize((int(px * 4 * .84),) * 2, Image.LANCZOS)
        bg.alpha_composite(e, ((px * 4 - e.width) // 2,) * 2)
        (res / f"mipmap-{dpi}").mkdir(parents=True, exist_ok=True)
        bg.resize((px, px), Image.LANCZOS).save(res / f"mipmap-{dpi}" / "ic_launcher.png")
        fg_px = px * 108 // 48
        fg = Image.new("RGBA", (fg_px, fg_px))
        e = emblem.resize((int(fg_px * .62),) * 2, Image.LANCZOS)
        fg.alpha_composite(e, ((fg_px - e.width) // 2,) * 2)
        fg.save(res / f"mipmap-{dpi}" / "ic_launcher_foreground.png")
    (res / "mipmap-anydpi-v26").mkdir(exist_ok=True)
    (res / "mipmap-anydpi-v26" / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n')
    (res / "values").mkdir(exist_ok=True)
    (res / "values" / "colors.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">#3B2516</color>\n'
        '    <color name="launch_background">#1A0F08</color>\n</resources>\n')
    store = Image.new("RGBA", (512, 512), (59, 37, 22, 255))
    e = emblem.resize((440, 440), Image.LANCZOS)
    store.alpha_composite(e, (36, 36))
    (OUT / "store").mkdir(parents=True, exist_ok=True)
    store.convert("RGB").save(OUT / "store" / "icon_512.png")


def main():
    n = 0
    for png in sorted((OUT / "icons").glob("*.png")):
        save_webp(Image.open(png), ICONS / f"{png.stem}.webp")
        n += 1
    m = 0
    for skill, key in SKILL_ICON.items():
        src = OUT / "icons" / f"{key}.png"
        if src.exists():
            medallion(Image.open(src)).save(ICONS / f"skill_{skill}.webp", "WEBP", quality=86, method=4)
            m += 1
    emblem_png = OUT / "brand" / "emblem.png"
    if emblem_png.exists():
        em = Image.open(emblem_png).convert("RGBA")
        em.crop(em.getbbox()).resize((512, 512), Image.LANCZOS).save(ROOT / "assets" / "brand" / "emblem.webp", "WEBP", quality=90)
        launcher(em.crop(em.getbbox()))
    total = sum(f.stat().st_size for f in ICONS.glob("*.webp"))
    print(f"icons {n}, skill medallions {m}, assets/icons total {total / 1e6:.1f} MB")


main()
