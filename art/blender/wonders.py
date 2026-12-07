"""Grand Wonder maquettes, baked in five build states each.

blender -b -P art/blender/wonders.py -- [key,key,...] [--size 384] [--samples 40]
Output: art/out/wonders/<key>_<state>.png, state 0 (staked plot) … 4 (complete).
Then: python art/realms_pack.py

Civic and trade architecture only: inns, aqueducts, halls, docks, works and
towers. No figures, no places of worship, no statues.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import cabinet as cb  # noqa: E402

TOP = 0.12
STATES = 5
PIECES = []  # (object, order 0..1)


def opt(flag, default):
    a = cb.args()
    return a[a.index(flag) + 1] if flag in a else default


def P(obj, t, mat):
    cb.assign(obj, M[mat])
    PIECES.append((obj, t))
    return obj


# ── Materials ──────────────────────────────────────────────────────────────
M = {}


def materials(ground):
    M.update({
        "walnut": cb.wood("walnut", (0.12, 0.06, 0.03), (0.30, 0.17, 0.08)),
        "brass": cb.metal("brass", (0.86, 0.62, 0.28), 0.25),
        "stone": cb.solid("stone", (0.72, 0.57, 0.40), 0.7),
        "stone_dark": cb.solid("stone_dark", (0.48, 0.40, 0.31), 0.75),
        "plaster": cb.solid("plaster", (0.86, 0.77, 0.62), 0.8),
        "brick": cb.solid("brick", (0.60, 0.32, 0.20), 0.8),
        "tile": cb.solid("tile", (0.62, 0.26, 0.15), 0.6),
        "blue_tile": cb.solid("blue_tile", (0.12, 0.36, 0.52), 0.35, coat=0.4),
        "timber": cb.solid("timber", (0.42, 0.26, 0.13), 0.7),
        "scaffold": cb.solid("scaffold", (0.55, 0.40, 0.24), 0.8),
        "cloth": cb.solid("cloth", (0.70, 0.20, 0.16), 0.9, sheen=0.5),
        "cloth2": cb.solid("cloth2", (0.20, 0.42, 0.32), 0.9, sheen=0.5),
        "sail": cb.solid("sail", (0.92, 0.88, 0.78), 0.9),
        "water": cb.solid("water", (0.08, 0.30, 0.38), 0.15, coat=0.4),
        "leaf": cb.solid("leaf", (0.20, 0.36, 0.14), 0.6),
        "lamp": emission("lamp", (1.0, 0.72, 0.35), 6.0),
        "ground": cb.solid("ground", ground, 0.9),
        "dye_r": cb.solid("dye_r", (0.62, 0.08, 0.10), 0.2, coat=0.5),
        "dye_b": cb.solid("dye_b", (0.10, 0.18, 0.55), 0.2, coat=0.5),
        "dye_y": cb.solid("dye_y", (0.85, 0.62, 0.10), 0.2, coat=0.5),
        "sack": cb.solid("sack", (0.70, 0.56, 0.36), 0.95),
        "glow": emission("glow", (1.0, 0.45, 0.12), 4.0),
    })


def emission(name, color, strength):
    mat, nt, bsdf = cb._principled(name)
    cb._set(bsdf, "Base Color", (*color, 1))
    cb._set(bsdf, "Emission Color", (*color, 1))
    cb._set(bsdf, "Emission Strength", strength)
    return mat


# ── Primitives ─────────────────────────────────────────────────────────────
def blk(t, mat, size, loc, rot=(0, 0, 0)):
    return P(cb.box("b", size, (loc[0], loc[1], TOP + loc[2]), rot), t, mat)


def cyl(t, mat, r, h, loc, verts=24):
    return P(cb.cylinder("c", r, h, (loc[0], loc[1], TOP + loc[2] + h / 2), verts=verts), t, mat)


def cone(t, mat, r1, r2, h, loc, verts=24):
    bpy.ops.mesh.primitive_cone_add(radius1=r1, radius2=r2, depth=h, vertices=verts,
                                    location=(loc[0], loc[1], TOP + loc[2] + h / 2))
    return P(bpy.context.active_object, t, mat)


def gable(t, mat, w, d, h, loc, rot_z=0.0):
    """Pitched roof: a triangular prism, ridge along X."""
    import bmesh
    me = bpy.data.meshes.new("roof")
    bm = bmesh.new()
    hw, hd = w / 2, d / 2
    v = [bm.verts.new(p) for p in [(-hw, -hd, 0), (hw, -hd, 0), (hw, hd, 0), (-hw, hd, 0), (-hw, 0, h), (hw, 0, h)]]
    for f in [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5), (0, 3, 2, 1)]:
        bm.faces.new([v[i] for i in f])
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("roof", me)
    bpy.context.collection.objects.link(o)
    o.location = (loc[0], loc[1], TOP + loc[2])
    o.rotation_euler = (0, 0, rot_z)
    return P(o, t, mat)


def arch(t0, t1, mat, cx, y, z, span, depth, n=9, thick=0.05):
    """Voussoirs of a round arch spanning X, springing at height z."""
    r = span / 2
    for i in range(n):
        a = math.pi * (i + 0.5) / n
        x = cx - math.cos(a) * r
        zz = z + math.sin(a) * r
        blk(t0 + (t1 - t0) * min(i, n - 1 - i) / (n / 2), mat, (math.pi * r / n * 1.02, depth, thick),
            (x, y, zz), (0, -(a - math.pi / 2), 0))


def wall_run(t0, t1, mat, a, b, h, thick=0.06, segs=6, crenels=True):
    """A wall from a to b in segments that rise one after another."""
    (x0, y0), (x1, y1) = a, b
    ang = math.atan2(y1 - y0, x1 - x0)
    L = math.hypot(x1 - x0, y1 - y0)
    for i in range(segs):
        f = (i + 0.5) / segs
        x, y = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f
        t = t0 + (t1 - t0) * (0.5 * i / segs)
        blk(t, mat, (L / segs + 0.002, thick, h * 0.5), (x, y, h * 0.25), (0, 0, ang))
        blk(t + (t1 - t0) * 0.5, mat, (L / segs + 0.002, thick, h * 0.5), (x, y, h * 0.75), (0, 0, ang))
        if crenels:
            blk(t1, mat, (L / segs * 0.5, thick * 1.05, h * 0.12), (x, y, h + h * 0.06), (0, 0, ang))


def tower(t0, t1, mat, x, y, r, h, cap="brass", verts=12):
    rings = 4
    for i in range(rings):
        cyl(t0 + (t1 - t0) * i / rings, mat, r, h / rings, (x, y, h * i / rings), verts)
    cyl(t1, cap if cap in M else mat, r * 1.15, h * 0.06, (x, y, h), verts)


def columns(t, mat, xs, ys, h, r=0.022):
    for x in xs:
        for y in ys:
            cyl(t, mat, r, h, (x, y, 0.0), 12)


def lin(a, b, n):
    return [a + (b - a) * i / (n - 1) for i in range(n)] if n > 1 else [(a + b) / 2]


# ── Archetypes ─────────────────────────────────────────────────────────────
def fort(kind):
    s = 0.62
    blk(0.0, "stone_dark", (2 * s + 0.1, 2 * s + 0.1, 0.03), (0, 0, 0.015))
    c = [(-s, -s), (s, -s), (s, s), (-s, s)]
    for i in range(4):
        a, b = c[i], c[(i + 1) % 4]
        if i == 0:
            wall_run(0.1, 0.55, "stone", a, (-0.12, -s), 0.22, segs=3)
            wall_run(0.1, 0.55, "stone", (0.12, -s), b, 0.22, segs=3)
        else:
            wall_run(0.1, 0.55, "stone", a, b, 0.22)
    for x, y in c:
        tower(0.1, 0.6, "stone", x, y, 0.08, 0.32, cap="tile")
    # Gate with an arch.
    for dx in (-0.14, 0.14):
        blk(0.25, "stone", (0.06, 0.12, 0.3), (dx, -s, 0.15))
    arch(0.5, 0.6, "stone", 0, -s, 0.2, 0.24, 0.12, n=7)
    blk(0.65, "stone", (0.36, 0.12, 0.06), (0, -s, 0.36))
    if kind == "inn":
        for side in (-1, 1):
            blk(0.6, "plaster", (0.9, 0.18, 0.14), (0, side * 0.38, 0.07))
            gable(0.85, "tile", 0.94, 0.22, 0.08, (0, side * 0.38, 0.14))
        cyl(0.7, "water", 0.12, 0.03, (0, 0, 0))
        cyl(0.6, "stone", 0.14, 0.02, (0, 0, 0))
    elif kind == "bazaar":
        for i, x in enumerate(lin(-0.38, 0.38, 4)):
            blk(0.55 + 0.05 * i, "plaster", (0.18, 0.9, 0.16), (x, 0.05, 0.08))
            P(cb.cylinder("vault", 0.09, 0.9, (x, 0.05, TOP + 0.16), (math.pi / 2, 0, 0), verts=24), 0.8 + 0.04 * i, "blue_tile" if i % 2 else "tile")
        for x in lin(-0.4, 0.4, 5):
            blk(0.95, "cloth" if int(x * 10) % 2 else "cloth2", (0.12, 0.08, 0.01), (x, -0.5, 0.1), (0.3, 0, 0))
    elif kind == "arsenal":
        for i, y in enumerate(lin(-0.3, 0.35, 3)):
            blk(0.6 + 0.08 * i, "brick", (0.85, 0.16, 0.16), (0, y, 0.08))
            gable(0.85 + 0.04 * i, "tile", 0.9, 0.2, 0.07, (0, y, 0.16))
        tower(0.6, 0.9, "stone", 0.0, 0.0, 0.06, 0.45, cap="brass")
    elif kind == "stables":
        for side in (-1, 1):
            blk(0.6, "timber", (0.9, 0.2, 0.1), (0, side * 0.36, 0.05))
            gable(0.85, "tile", 0.95, 0.24, 0.07, (0, side * 0.36, 0.1))
        for x in lin(-0.4, 0.4, 7):
            cyl(0.7, "timber", 0.008, 0.07, (x, 0.0, 0.0), 6)
        blk(0.9, "timber", (0.82, 0.01, 0.01), (0, 0.0, 0.06))
        for x in (-0.3, 0.2):
            cone(0.95, "sack", 0.06, 0.0, 0.07, (x, 0.12, 0.0), 12)  # hay ricks


def arches(kind):
    n = {"aqueduct": 6, "viaduct": 5, "road": 3}[kind]
    span = 1.8 / n
    if kind == "viaduct":
        # Two cliffs and a gorge.
        for side in (-1, 1):
            blk(0.0, "stone_dark", (0.3, 0.7, 0.55), (side * 1.05, 0, 0.275))
        blk(0.0, "water", (1.8, 0.7, 0.01), (0, 0, 0.005))
        levels = [(0.0, 0.26), (0.26, 0.26)]
    elif kind == "aqueduct":
        blk(0.0, "ground", (2.0, 0.7, 0.02), (0, 0, 0.01))
        levels = [(0.0, 0.3)]
    else:
        blk(0.0, "ground", (2.0, 1.1, 0.02), (0, 0, 0.01))
        levels = [(0.0, 0.1)]
    for li, (z0, ph) in enumerate(levels):
        tl = li / len(levels)
        for i in range(n + 1):
            x = -0.9 + i * span
            blk(0.05 + 0.4 * tl + 0.15 * i / n, "stone", (0.07, 0.16, ph), (x, 0, z0 + ph / 2))
        for i in range(n):
            x = -0.9 + (i + 0.5) * span
            arch(0.35 + 0.4 * tl, 0.55 + 0.4 * tl, "stone", x, 0, z0 + ph - span * 0.42, span * 0.86, 0.16, n=9)
        blk(0.6 + 0.35 * tl, "stone", (1.86, 0.18, 0.04), (0, 0, z0 + ph + 0.02))
    top = sum(ph for _, ph in levels)
    if kind == "aqueduct":
        blk(0.85, "stone", (1.86, 0.03, 0.05), (0, 0.075, top + 0.06))
        blk(0.85, "stone", (1.86, 0.03, 0.05), (0, -0.075, top + 0.06))
        blk(0.95, "water", (1.84, 0.12, 0.01), (0, 0, top + 0.06))
        for x in (-0.9, 0.9):
            tower(0.7, 0.95, "brick", x, 0.3, 0.06, 0.16, cap="tile")
    elif kind == "viaduct":
        blk(0.95, "stone_dark", (1.9, 0.14, 0.01), (0, 0, top + 0.045))
        for x in lin(-0.85, 0.85, 8):
            blk(0.97, "stone", (0.03, 0.02, 0.04), (x, 0.08, top + 0.06))
    else:
        blk(0.7, "stone_dark", (2.0, 0.18, 0.01), (0, -0.25, 0.02))
        for i, x in enumerate((-0.7, 0.0, 0.7)):
            blk(0.5 + 0.1 * i, "plaster", (0.24, 0.18, 0.12), (x, 0.3, 0.06))
            gable(0.85 + 0.05 * i, "tile", 0.28, 0.22, 0.07, (x, 0.3, 0.12))
        for x in lin(-0.9, 0.9, 6):
            cyl(0.9, "stone", 0.012, 0.05, (x, -0.38, 0.0), 8)


def spire(kind):
    blk(0.0, "stone_dark", (0.8, 0.8, 0.06), (0, 0, 0.03))
    if kind == "lighthouse":
        blk(0.0, "water", (2.0, 1.2, 0.01), (0, 0, 0.0))
    h = 0.06
    r = 0.24
    for i in range(6):
        seg = 0.24
        cone(0.1 + 0.12 * i, "stone" if i % 2 == 0 else "plaster", r, r * 0.9, seg, (0, 0, h), verts=8)
        h += seg
        r *= 0.86
        if i in (2, 4):
            cyl(0.2 + 0.12 * i, "stone_dark", r * 1.25, 0.02, (0, 0, h), 8)
            h += 0.02
    if kind == "lighthouse":
        cyl(0.88, "lamp", r * 0.8, 0.12, (0, 0, h), 16)
        for k in range(6):
            a = k * math.tau / 6
            cyl(0.9, "brass", 0.006, 0.12, (math.cos(a) * r * 0.85, math.sin(a) * r * 0.85, h), 6)
        cone(0.97, "brass", r, 0.01, 0.12, (0, 0, h + 0.12), 16)
    else:
        cyl(0.88, "stone", r * 1.3, 0.03, (0, 0, h), 8)
        for k, rot in enumerate((0, math.pi / 2, math.pi / 4)):
            P(cb.torus("ring", 0.09, 0.006, (0, 0, TOP + h + 0.13), (rot, 0, k)), 0.96, "brass")
        cyl(0.94, "brass", 0.01, 0.1, (0, 0, h + 0.03), 8)
    for x, y in ((-0.3, -0.3), (0.3, -0.3), (0.3, 0.3), (-0.3, 0.3)):
        blk(0.05, "stone", (0.08, 0.08, 0.1), (x, y, 0.1))


def hall(kind, seed):
    rnd = random.Random(seed)
    W, D = 1.3, 0.8
    blk(0.0, "stone_dark", (W + 0.2, D + 0.2, 0.06), (0, 0, 0.03))
    blk(0.08, "stone", (W, D, 0.04), (0, 0, 0.08))
    ncol = 7 + seed % 3
    columns(0.3, "stone", lin(-W / 2 + 0.06, W / 2 - 0.06, ncol), [-D / 2 + 0.06], 0.3)
    blk(0.35, "plaster", (W - 0.2, D - 0.25, 0.3), (0, 0.06, 0.25))
    blk(0.6, "stone", (W, D, 0.04), (0, 0, 0.42))
    for x in lin(-W / 2 + 0.1, W / 2 - 0.1, 6):
        blk(0.62, "blue_tile", (0.08, 0.005, 0.12), (x, -D / 2 + 0.125, 0.24))
    if kind in ("archive", "ledger"):
        blk(0.7, "plaster", (W * 0.6, D * 0.6, 0.22), (0, 0.06, 0.55))
        gable(0.9, "tile", W * 0.66, D * 0.66, 0.14, (0, 0.06, 0.66))
        for x in lin(-W * 0.25, W * 0.25, 5):
            blk(0.8, "timber", (0.05, 0.005, 0.08), (x, -D * 0.3 + 0.06, 0.55))
    elif kind in ("optics", "gems"):
        blk(0.75, "stone", (0.36, 0.36, 0.18), (0, 0.06, 0.53))
        P(cb.torus("ring", 0.12, 0.008, (0, 0.06, TOP + 0.74), (math.pi / 2, 0, 0.4)), 0.95, "brass")
        P(cb.torus("ring", 0.12, 0.008, (0, 0.06, TOP + 0.74), (0, math.pi / 2, 0)), 0.95, "brass")
        cyl(0.9, "brass", 0.015, 0.12, (0, 0.06, 0.62), 8)
    elif kind == "hospital":
        for side in (-1, 1):
            blk(0.6, "plaster", (0.35, D, 0.2), (side * (W / 2 + 0.2), 0, 0.12))
            gable(0.85, "tile", 0.38, D + 0.04, 0.08, (side * (W / 2 + 0.2), 0, 0.22), rot_z=math.pi / 2)
        for i in range(12):
            x, y = rnd.uniform(-0.6, 0.6), rnd.uniform(-0.75, -0.5)
            P(cb.sphere("shrub", 0.035, (x, y, TOP + 0.08)), 0.97, "leaf")
        blk(0.9, "stone", (1.4, 0.03, 0.06), (0, -0.82, 0.09))
    elif kind == "silk":
        gable(0.85, "tile", W + 0.06, D + 0.06, 0.16, (0, 0, 0.44))
        for x in lin(-0.5, 0.5, 5):
            blk(0.95, "cloth" if x < 0 else "cloth2", (0.06, 0.003, 0.18), (x, -D / 2 - 0.02, 0.22))
    elif kind == "pearl":
        blk(0.0, "water", (2.2, 0.7, 0.01), (0, -0.85, 0.0))
        blk(0.5, "stone", (1.6, 0.25, 0.08), (0, -0.62, 0.04))
        for x in lin(-0.6, 0.6, 4):
            P(cb.sphere("pearl", 0.03, (x, -0.62, TOP + 0.1)), 0.97, "plaster")
        gable(0.85, "blue_tile", W + 0.06, D + 0.06, 0.12, (0, 0, 0.44))


def docks(kind):
    blk(0.0, "stone_dark", (2.0, 1.3, 0.05), (0, 0, 0.025))
    blk(0.0, "water", (1.2, 0.6, 0.01), (0, -0.25, 0.05))
    for side in (-1, 1):
        wall_run(0.1, 0.4, "stone", (side * 0.62, -0.6), (side * 0.62, 0.15), 0.08, segs=4, crenels=False)
    blk(0.2, "stone", (1.3, 0.12, 0.08), (0, 0.2, 0.04))
    # Ship on its cradle: keel, ribs, then planking, then masts.
    blk(0.3, "timber", (0.9, 0.03, 0.03), (0, -0.25, 0.09))
    for i, x in enumerate(lin(-0.38, 0.38, 9)):
        w = 0.16 * math.cos(x / 0.45 * math.pi / 2) + 0.02
        P(cb.torus("rib", w, 0.008, (x, -0.25, TOP + 0.09 + w * 0.6), (0, math.pi / 2, 0)), 0.4 + 0.03 * i, "timber")
    hull = cb.sphere("hull", 0.5, (0, -0.25, TOP + 0.2), scale=(1.0, 0.36, 0.3))
    P(hull, 0.75, "timber")
    blk(0.8, "timber", (0.9, 0.3, 0.02), (0, -0.25, 0.27))
    for x in (-0.15, 0.2):
        cyl(0.9, "timber", 0.012, 0.6, (x, -0.25, 0.28), 8)
    blk(0.95, "sail", (0.3, 0.01, 0.3), (0.2, -0.24, 0.6))
    # Cranes and sheds.
    for x in (-0.85, 0.85):
        for d in (-0.04, 0.04):
            blk(0.5, "timber", (0.02, 0.02, 0.5), (x + d, 0.0, 0.25), (0, d * 6, 0))
        blk(0.6, "timber", (0.02, 0.4, 0.02), (x, -0.15, 0.5))
    for i, x in enumerate((-0.5, 0.0, 0.5)):
        blk(0.55 + 0.05 * i, "brick", (0.38, 0.28, 0.14), (x, 0.48, 0.07))
        gable(0.85 + 0.03 * i, "tile", 0.42, 0.32, 0.08, (x, 0.48, 0.14))
    if kind == "ocean":
        for x in (-0.3, 0.3):
            tower(0.6, 0.9, "stone", x, 0.3, 0.05, 0.3, cap="brass")


def works(kind):
    blk(0.0, "ground", (2.0, 1.2, 0.03), (0, 0, 0.015))
    if kind == "bloomery":
        for i, x in enumerate(lin(-0.7, 0.7, 5)):
            z = 0.03 * i
            blk(0.05 + 0.05 * i, "stone_dark", (0.3, 0.6, z + 0.03), (x, 0.1, (z + 0.03) / 2))
            cone(0.25 + 0.1 * i, "brick", 0.1, 0.05, 0.3, (x, 0.15, z + 0.03), 16)
            cyl(0.8, "glow", 0.04, 0.02, (x, 0.15, z + 0.33), 12)
        blk(0.2, "water", (2.0, 0.14, 0.01), (0, -0.4, 0.035))
        P(cb.torus("wheel", 0.14, 0.015, (-0.2, -0.33, TOP + 0.15), (math.pi / 2, 0, 0)), 0.75, "timber")
        for k in range(6):
            blk(0.8, "timber", (0.28, 0.012, 0.012), (-0.2, -0.33, 0.15), (0, k * math.pi / 6, 0))
        blk(0.85, "timber", (0.6, 0.06, 0.04), (0.2, -0.3, 0.1))
    elif kind == "kilns":
        for i in range(8):
            x = -0.8 + i * 0.22
            z = 0.04 * i
            blk(0.05 + 0.05 * i, "stone_dark", (0.24, 0.5, z + 0.03), (x, 0, (z + 0.03) / 2))
            P(cb.cylinder("chamber", 0.12, 0.2, (x, 0, TOP + z + 0.05), (math.pi / 2, 0, 0), verts=24), 0.4 + 0.06 * i, "brick")
        cyl(0.92, "brick", 0.04, 0.35, (0.85, 0, 0.3), 12)
        for i, x in enumerate(lin(-0.7, 0.2, 4)):
            cone(0.95, "blue_tile", 0.04, 0.025, 0.08, (x, -0.42, 0.03), 16)
    elif kind == "dye":
        blk(0.0, "water", (2.0, 0.2, 0.01), (0, -0.48, 0.03))
        mats = ["dye_r", "dye_b", "dye_y"]
        for row in range(3):
            z = 0.05 * row
            blk(0.05 + 0.1 * row, "stone", (1.8, 0.28, z + 0.04), (0, -0.25 + row * 0.28, (z + 0.04) / 2))
            for i, x in enumerate(lin(-0.75, 0.75, 6)):
                cyl(0.35 + 0.15 * row, "stone", 0.09, 0.06, (x, -0.25 + row * 0.28, z + 0.04), 24)
                cyl(0.75 + 0.05 * row, mats[(i + row) % 3], 0.075, 0.005, (x, -0.25 + row * 0.28, z + 0.1), 24)
        for x in lin(-0.6, 0.6, 4):
            blk(0.95, mats[int((x + 1) * 2) % 3], (0.2, 0.003, 0.14), (x, 0.55, 0.12))
            cyl(0.9, "timber", 0.006, 0.22, (x - 0.1, 0.55, 0.0), 6)


def seawall():
    blk(0.0, "water", (2.2, 1.6, 0.01), (0, 0, 0.0))
    blk(0.0, "stone_dark", (0.5, 1.4, 0.2), (-0.85, 0, 0.1))
    n = 14
    for i in range(n):
        a = -math.pi * 0.55 + math.pi * 0.85 * i / (n - 1)
        x, y = -0.6 + math.cos(a) * 0.95, math.sin(a) * 0.65
        t = 0.1 + 0.6 * i / n
        blk(t, "stone_dark", (0.16, 0.14, 0.08), (x, y, 0.04), (0, 0, a + math.pi / 2))
        blk(t + 0.15, "stone", (0.15, 0.12, 0.08), (x, y, 0.12), (0, 0, a + math.pi / 2))
    for a in (-math.pi * 0.55, math.pi * 0.3):
        tower(0.7, 0.95, "stone", -0.6 + math.cos(a) * 0.95, math.sin(a) * 0.65, 0.07, 0.3, cap="brass")


def windmills():
    blk(0.0, "ground", (2.0, 1.2, 0.03), (0, 0, 0.015))
    P(cb.sphere("ridge", 1.0, (0, 0.1, TOP - 0.25), scale=(0.95, 0.42, 0.42)), 0.0, "ground")
    for i, x in enumerate(lin(-0.66, 0.66, 5)):
        z = 0.17 * math.sqrt(max(0.0, 1 - (x / 0.95) ** 2)) - 0.02
        t = 0.1 + 0.15 * i
        cone(t, "plaster", 0.075, 0.055, 0.3, (x, 0.1, z), 16)
        cone(t + 0.1, "tile", 0.065, 0.0, 0.08, (x, 0.1, z + 0.3), 16)
        hub = Vector((x, 0.1 - 0.075, TOP + z + 0.26))
        cyl(t + 0.15, "timber", 0.012, 0.03, (x, 0.02, z + 0.245), 8)
        for k in range(4):
            a = k * math.pi / 2 + i * 0.35
            d = Vector((math.cos(a), 0, math.sin(a)))
            o = blk(min(1.0, t + 0.2), "sail", (0.22, 0.008, 0.05), (0, 0, 0))
            o.location = hub + d * 0.12
            o.rotation_euler = (0, -a, 0)


def warehouses():
    blk(0.0, "ground", (2.0, 1.3, 0.03), (0, 0, 0.015))
    blk(0.0, "water", (2.0, 0.3, 0.01), (0, -0.62, 0.03))
    blk(0.1, "stone", (2.0, 0.12, 0.06), (0, -0.42, 0.03))
    for i, (x, y) in enumerate(((-0.6, 0.0), (0.0, 0.05), (0.6, 0.0), (-0.3, 0.45), (0.35, 0.45))):
        t = 0.15 + 0.1 * i
        blk(t, "plaster" if i % 2 else "stone", (0.42, 0.3, 0.2), (x, y, 0.1))
        gable(t + 0.35, "tile", 0.46, 0.34, 0.1, (x, y, 0.2))
    rnd = random.Random(7)
    for k in range(18):
        x = rnd.uniform(-0.8, 0.8)
        P(cb.sphere("sack", 0.03, (x, -0.33 + rnd.uniform(-0.02, 0.02), TOP + 0.04 + 0.03 * (k % 2)), scale=(1.2, 0.9, 0.7)), 0.95, "sack")


WONDERS = {
    "caravanserai_network": (lambda: fort("inn"), (0.78, 0.60, 0.38)),
    "qanat_aqueduct": (lambda: arches("aqueduct"), (0.86, 0.82, 0.74)),
    "house_of_optics": (lambda: hall("optics", 1), (0.42, 0.50, 0.26)),
    "pass_viaduct": (lambda: arches("viaduct"), (0.40, 0.46, 0.26)),
    "bazaar_citadel": (lambda: fort("bazaar"), (0.70, 0.38, 0.22)),
    "monsoon_lighthouse": (lambda: spire("lighthouse"), (0.5, 0.5, 0.5)),
    "imperial_drydock": (lambda: docks("imperial"), (0.5, 0.5, 0.5)),
    "silk_exchange": (lambda: hall("silk", 2), (0.42, 0.55, 0.26)),
    "chart_archive": (lambda: hall("archive", 3), (0.30, 0.28, 0.30)),
    "remount_stations": (lambda: fort("stables"), (0.60, 0.60, 0.32)),
    "bloomery_works": (lambda: works("bloomery"), (0.40, 0.36, 0.32)),
    "pearl_exchange": (lambda: hall("pearl", 4), (0.85, 0.76, 0.55)),
    "spice_quarter": (lambda: warehouses(), (0.78, 0.66, 0.46)),
    "dyeworks": (lambda: works("dye"), (0.40, 0.50, 0.26)),
    "survey_tower": (lambda: spire("survey"), (0.88, 0.90, 0.93)),
    "cape_sea_wall": (lambda: seawall(), (0.5, 0.5, 0.5)),
    "ocean_shipyard": (lambda: docks("ocean"), (0.5, 0.5, 0.5)),
    "canyon_arsenal": (lambda: fort("arsenal"), (0.70, 0.38, 0.22)),
    "gem_guildhall": (lambda: hall("gems", 5), (0.86, 0.82, 0.74)),
    "grand_hospital": (lambda: hall("hospital", 6), (0.42, 0.55, 0.26)),
    "post_road": (lambda: arches("road"), (0.60, 0.60, 0.32)),
    "windmill_row": (lambda: windmills(), (0.40, 0.50, 0.26)),
    "porcelain_kilns": (lambda: works("kilns"), (0.42, 0.55, 0.26)),
    "guild_ledger_hall": (lambda: hall("ledger", 7), (0.78, 0.66, 0.46)),
}


# ── Bake ───────────────────────────────────────────────────────────────────
def plinth():
    base = cb.box("plinth", (2.3, 1.6, TOP), (0, 0, TOP / 2))
    cb.bevel(base, 0.02, 3)
    cb.assign(base, M["walnut"])
    cb.assign(cb.box("trim", (2.32, 1.62, 0.015), (0, 0, TOP * 0.55)), M["brass"])


def scaffold(state):
    """Timber poles around the pieces that will be built next."""
    lo, hi = state / (STATES - 1), (state + 1) / (STATES - 1)
    nxt = [o for o, t in PIECES if lo < t <= hi and max(o.dimensions) > 0.12]
    made = []
    for o in nxt[:10]:
        bb = [o.matrix_world @ Vector(c) for c in o.bound_box]
        x0, x1 = min(p.x for p in bb) - 0.02, max(p.x for p in bb) + 0.02
        y0, y1 = min(p.y for p in bb) - 0.02, max(p.y for p in bb) + 0.02
        z1 = max(p.z for p in bb)
        for x in (x0, x1):
            for y in (y0, y1):
                c = cb.cylinder("pole", 0.005, z1 - TOP, (x, y, (z1 + TOP) / 2), verts=6)
                cb.assign(c, M["scaffold"])
                made.append(c)
        for z in (TOP + (z1 - TOP) * 0.5, z1):
            b = cb.box("ledger", (x1 - x0, 0.008, 0.008), ((x0 + x1) / 2, y0, z))
            cb.assign(b, M["scaffold"])
            made.append(b)
    return made


def stakes():
    """State 0: the plot marked out with stakes and cord."""
    made = []
    pts = [o.matrix_world @ Vector(c) for o, t in PIECES if t <= 0.01 for c in o.bound_box]
    if not pts:
        return made
    x0, x1 = min(p.x for p in pts), max(p.x for p in pts)
    y0, y1 = min(p.y for p in pts), max(p.y for p in pts)
    for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
        c = cb.cylinder("stake", 0.008, 0.08, (x, y, TOP + 0.07), verts=6)
        cb.assign(c, M["scaffold"])
        made.append(c)
    return made


def bake(key, size, samples):
    PIECES.clear()
    M.clear()
    cb.reset_scene(size, samples)
    build, ground = WONDERS[key]
    materials(ground)
    plinth()
    build()
    cb.studio(target_height=1.2)
    cb.frame(elevation_deg=34, azimuth_deg=-28, lens=70, margin=0.95)
    for state in range(STATES):
        frac = state / (STATES - 1)
        for o, t in PIECES:
            o.hide_render = t > frac + 1e-6 and not (state == 0 and t <= 0.01)
        extra = stakes() if state == 0 else (scaffold(state) if state < STATES - 1 else [])
        cb.render(os.path.join(cb.OUT, "wonders", f"{key}_{state}.png"))
        for o in extra:
            bpy.data.objects.remove(o, do_unlink=True)


if __name__ == "__main__":
    picks = [a for a in cb.args() if not a.startswith("--") and not a.isdigit()]
    keys = picks[0].split(",") if picks else list(WONDERS)
    for k in keys:
        bake(k, int(opt("--size", 384)), int(opt("--samples", 40)))
