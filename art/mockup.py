"""Compose a full-screen mockup from the baked UI kit (9-slice like Flutter's centerSlice)."""
import json
import sys

from PIL import Image, ImageDraw, ImageFont

UI = 'art/out/ui'
SL = json.load(open(f'{UI}/ui_kit.json'))
W, H = 1080, 2340
F = lambda name, size: ImageFont.truetype(f'assets/fonts/{name}.ttf', size)
DISPLAY = lambda s: F('CormorantGaramond-700', s)
BODY = lambda s: F('AlegreyaSans-500', s)
BOLD = lambda s: F('AlegreyaSans-800', s)
INK, BRASS, PAPER = (42, 29, 18), (216, 168, 78), (244, 233, 210)


def ui(name):
    return Image.open(f'{UI}/{name}.png').convert('RGBA')


def nine(name, w, h, scale=1.0):
    src = ui(name)
    inset = SL.get(name, 0)
    if not inset:
        return src.resize((w, h), Image.LANCZOS)
    i = inset
    o = int(inset * scale)
    out = Image.new('RGBA', (w, h))
    sw, sh = src.size
    cols = [(0, i, 0, o), (i, sw - i, o, w - o), (sw - i, sw, w - o, w)]
    rows = [(0, i, 0, o), (i, sh - i, o, h - o), (sh - i, sh, h - o, h)]
    for (sx0, sx1, dx0, dx1) in cols:
        for (sy0, sy1, dy0, dy1) in rows:
            if dx1 <= dx0 or dy1 <= dy0:
                continue
            out.paste(src.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.LANCZOS), (dx0, dy0))
    return out


def icon(key, size):
    return Image.open(f'assets/icons/{key}.webp').convert('RGBA').resize((size, size), Image.LANCZOS)


def put(canvas, im, x, y):
    canvas.alpha_composite(im, (int(x), int(y)))


def text(d, xy, s, font, fill=INK, anchor='la'):
    d.text(xy, s, font=font, fill=fill, anchor=anchor)


def slot_card(c, d, x, y, w, h, key, title, sub, prog):
    put(c, nine('panel_parchment', w, h, .55), x, y)
    put(c, nine('well', 150, 150), x + 26, y + (h - 150) // 2)
    put(c, icon(key, 132), x + 35, y + (h - 132) // 2)
    text(d, (x + 200, y + 40), title, DISPLAY(40))
    text(d, (x + 200, y + 92), sub, BODY(28), (94, 70, 48))
    tw = w - 240
    put(c, nine('tube_track', tw, 40), x + 196, y + h - 72)
    put(c, nine('tube_fill', max(40, int((tw - 16) * prog)), 26), x + 204, y + h - 65)


def main(out):
    c = ui('bg_desk').resize((W, H))
    d = ImageDraw.Draw(c)
    # Top beam
    put(c, ui('beam_top').resize((W, 230)), 0, 0)
    text(d, (W // 2, 92), 'SILK & STEEL', DISPLAY(58), BRASS, 'mm')
    text(d, (W // 2, 150), 'Winter · day 3 of 7   ·   4 / 4 slots', BODY(30), PAPER, 'mm')
    put(c, ui('badge').resize((86, 86)), 60, 72)
    text(d, (103, 115), '42', BOLD(34), PAPER, 'mm')
    text(d, (W - 70, 115), '12.4k', BOLD(40), BRASS, 'rm')
    # Activity stage placeholder (animated scene goes here)
    put(c, nine('panel_leather', 1000, 520, .7), 40, 260)
    text(d, (W // 2, 330), 'The Forge', DISPLAY(50), BRASS, 'mm')
    put(c, icon('shamshir_5', 300), W // 2 - 150, 360)
    put(c, nine('tube_track', 760, 44), 160, 690)
    put(c, nine('tube_fill', 470, 30), 168, 697)
    # Divider
    put(c, ui('divider').resize((900, 54)), 90, 815)
    text(d, (W // 2, 805), 'PARALLEL WORKSHOPS', BOLD(26), (122, 84, 24), 'mm')
    # Slot cards
    y = 870
    for key, title, sub, p in (('shamshir_5', 'Watered Steel Shamshir', 'Bladesmithing · mastery 34 · 6.2s', .62),
                               ('raw_forestry_10', 'Cedar Log', 'Forestry · mastery 51 · 3.1s', .3),
                               ('trading_dhow_4', 'Caravan to Pearl Gulf', 'Land Caravan Logistics · 4m 10s', .8),
                               ('unit_redSandRaiders_skirmisher', 'Road to Qasr al-Saqr', 'Expedition · 2 units · patrol', .45)):
        slot_card(c, d, 40, y, 1000, 250, key, title, sub, p)
        y += 270
    # Bottom nav
    put(c, ui('nav_bar').resize((W, 230)), 0, H - 230)
    for i, (k, label) in enumerate((('skill_grand_command', 'Desk'), ('skill_bladesmithing', 'Skills'), ('storage_jar_4', 'Bank'),
                                    ('chart_5', 'Atlas'), ('player_vanguard', 'Force'))):
        cx = 108 + i * 216
        put(c, ui('nav_active' if i == 0 else 'nav_idle').resize((150, 150)), cx - 75, H - 205)
        put(c, icon(k, 104), cx - 52, H - 182)
        text(d, (cx, H - 38), label, BOLD(28), BRASS if i == 0 else PAPER, 'mm')
    c.convert('RGB').save(out)


main(sys.argv[1] if len(sys.argv) > 1 else 'art/out/mockup_desk.png')
