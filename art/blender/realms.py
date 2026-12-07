"""Realm diorama tiles for the Atlas: a turned walnut plinth carrying a carved
terrain model of each realm (dunes, river valley, salt pan, cedar hills …).

blender -b -P art/blender/realms.py -- [dunes,rivers,...] [--size 384] [--samples 48]
Output: art/out/realms/<id>.png (transparent). Then: python art/realms_pack.py
No figures: only land, water, trees, walls and roofs.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector, noise  # noqa: E402

import cabinet as cb  # noqa: E402

TOP = 0.16  # plinth top
VS = 1.7  # vertical exaggeration of the carved relief
BASE = 0.07  # seabeds sit this far below the land datum
R = 0.94  # terrain radius


def opt(flag, default):
    a = cb.args()
    return a[a.index(flag) + 1] if flag in a else default


# ── Biomes ─────────────────────────────────────────────────────────────────
# Each realm: height(x, y) in model units above the plinth, water level (or
# None), and colour stops by height [(h, rgb), ...], plus props.
def fbm(x, y, seed, octaves=4, scale=1.0):
    return noise.fractal(Vector((x * scale + seed * 7.1, y * scale - seed * 3.3, seed)), 0.6, 2.0, octaves)


def ridged(x, y, seed, scale=1.0):
    return noise.ridged_multi_fractal(Vector((x * scale + seed, y * scale, seed * .5)), 0.9, 2.1, 5, 1.0, 2.0)


def edge(x, y):
    d = math.hypot(x, y) / R
    return max(0.0, min(1.0, (1 - d) / 0.18))


SAND = [(0.0, (0.50, 0.26, 0.10)), (0.08, (0.74, 0.42, 0.17)), (0.16, (0.92, 0.62, 0.30))]
GREEN = [(0.0, (0.55, 0.47, 0.30)), (0.02, (0.33, 0.45, 0.20)), (0.14, (0.42, 0.52, 0.24)), (0.3, (0.55, 0.50, 0.36))]
ROCK = [(0.0, (0.30, 0.27, 0.24)), (0.2, (0.42, 0.38, 0.33)), (0.4, (0.55, 0.52, 0.48))]
SNOW = [(0.0, (0.36, 0.40, 0.42)), (0.18, (0.50, 0.52, 0.55)), (0.3, (0.90, 0.92, 0.95))]
SEABED = [(-1.0, (0.10, 0.18, 0.22)), (-0.02, (0.70, 0.62, 0.42)), (0.01, (0.82, 0.72, 0.48)), (0.04, (0.36, 0.48, 0.22)), (0.2, (0.42, 0.40, 0.30))]


def realm(key):
    s = sum(map(ord, key))
    if key == "dunes":
        return dict(h=lambda x, y: edge(x, y) * (0.04 + 0.06 * (math.sin(x * 6 + y * 2 + fbm(x, y, s, 3, 1.5) * 2.0) * .5 + .5) + 0.015 * fbm(x, y, s, 3, 3)),
                    water=None, ramp=SAND, props=[("tower", (0.35, -0.2)), ("palms", (-0.45, 0.25), 4)])
    if key == "rivers":
        def h(x, y):
            river = abs(y - 0.25 * math.sin(x * 3.2)) * 3
            return edge(x, y) * (0.03 + 0.10 * min(1, river) + 0.05 * fbm(x, y, s, 4, 2)) - 0.03 * max(0, 1 - river)
        return dict(h=h, water=0.035, water_rgb=(0.16, 0.36, 0.42), ramp=SEABED, props=[("trees", (0.3, 0.55), 6), ("houses", (-0.4, -0.45), 4), ("bridge", (0.0, 0.0))])
    if key == "salt_flats":
        return dict(h=lambda x, y: edge(x, y) * (0.02 + 0.006 * fbm(x, y, s, 2, 8) + 0.16 * max(0, abs(fbm(x, y, s, 3, 1.4)) - 0.35)),
                    water=None, ramp=[(0.0, (0.86, 0.84, 0.80)), (0.04, (0.95, 0.94, 0.91)), (0.08, (0.70, 0.55, 0.42))], props=[("tower", (-0.2, 0.3))])
    if key == "cedar_highlands":
        return dict(h=lambda x, y: edge(x, y) * (0.05 + 0.13 * (fbm(x, y, s, 4, 1.4) * .5 + .5)),
                    water=None, ramp=GREEN, props=[("cedars", (0.0, 0.0), 22), ("fort", (0.35, -0.35))])
    if key in ("spice_straits", "pearl_gulf", "storm_cape"):
        def h(x, y, key=key):
            if key == "spice_straits":
                land = abs(x) * 2.2 - 0.6
            elif key == "pearl_gulf":
                land = math.hypot(x, y + 0.9) * -2 + 1.4 if y < 0.2 else 0.9 - math.hypot(x, y - 0.2) * 1.6
                land = max(land, (abs(x) - 0.55) * 3)
            else:
                land = (x + 0.35) * 2.5
            cliff = 0.18 if key == "storm_cape" else 0.08
            return edge(x, y) * (-0.05 + cliff * max(-0.4, min(1.0, land + 0.3 * fbm(x, y, s, 4, 2))))
        props = [("palms", (0.62, 0.1), 5), ("houses", (-0.6, -0.2), 4)] if key != "storm_cape" else [("tower", (-0.55, 0.1)), ("rocks", (0.3, 0.2), 6)]
        return dict(h=h, water=0.0, water_rgb=(0.08, 0.30, 0.38) if key != "storm_cape" else (0.10, 0.20, 0.26),
                    ramp=SEABED, props=props, waves=0.012 if key == "storm_cape" else 0.004)
    if key == "silk_terraces":
        def h(x, y):
            base = 0.05 + 0.28 * (fbm(x, y, s, 3, 1.1) * .5 + .5) * (1 - 0.4 * math.hypot(x, y))
            return edge(x, y) * (math.floor(base / 0.035) * 0.035)
        return dict(h=h, water=None, ramp=[(0.0, (0.42, 0.34, 0.22)), (0.03, (0.36, 0.55, 0.22)), (0.2, (0.48, 0.62, 0.28))],
                    props=[("trees", (-0.5, 0.4), 5), ("houses", (0.35, -0.4), 3)])
    if key == "coral_archipelago":
        def h(x, y):
            isl = max(0.0, fbm(x, y, s, 3, 2.0) - 0.1) * 0.16
            return edge(x, y) * (-0.04 + isl)
        return dict(h=h, water=0.0, water_rgb=(0.10, 0.52, 0.55), ramp=SEABED, props=[("palms", (0.0, 0.0), 8)], waves=0.003)
    if key == "steppe":
        return dict(h=lambda x, y: edge(x, y) * (0.04 + 0.04 * (fbm(x, y, s, 3, 1.2) * .5 + .5)),
                    water=None, ramp=[(0.0, (0.55, 0.50, 0.30)), (0.05, (0.66, 0.62, 0.32)), (0.08, (0.52, 0.58, 0.28))],
                    props=[("yurts", (0.1, -0.2), 5), ("road", (0, 0))])
    if key in ("iron_mountains", "obsidian_passes", "frost_peaks"):
        sc = {"iron_mountains": 1.5, "obsidian_passes": 2.0, "frost_peaks": 1.2}[key]
        amp = {"iron_mountains": 0.13, "obsidian_passes": 0.10, "frost_peaks": 0.17}[key]

        def h(x, y, sc=sc, amp=amp):
            pass_ = 1 - math.exp(-((y - 0.15 * math.sin(x * 2)) ** 2) / 0.02) if key == "obsidian_passes" else 1
            return edge(x, y) * (0.04 + amp * max(0, ridged(x, y, s, sc) - 0.3) * pass_)
        ramp = {"iron_mountains": ROCK,
                "obsidian_passes": [(0.0, (0.10, 0.09, 0.10)), (0.1, (0.18, 0.16, 0.18)), (0.25, (0.30, 0.27, 0.30))],
                "frost_peaks": SNOW}[key]
        props = [("forge", (-0.4, -0.45))] if key == "iron_mountains" else [("tower", (0.45, -0.45))]
        return dict(h=h, water=None, ramp=ramp, props=props)
    if key == "canyon_citadels":
        def h(x, y):
            m = fbm(x, y, s, 3, 1.6) * .5 + .5
            canyon = abs(x * 0.6 + y * 0.8 - 0.1 * math.sin(y * 5)) < 0.12
            mesa = 0.04 if canyon else (0.06 + math.floor(m * 4) * 0.055)
            return edge(x, y) * mesa
        return dict(h=h, water=None, ramp=[(0.0, (0.48, 0.22, 0.12)), (0.08, (0.66, 0.32, 0.17)), (0.2, (0.80, 0.48, 0.28))],
                    props=[("fort", (-0.35, 0.3)), ("fort", (0.4, -0.25))])
    if key in ("monsoon_sea", "deep_ocean"):
        return dict(h=lambda x, y: edge(x, y) * (-0.06 + 0.2 * max(0, fbm(x, y, s, 3, 2) - 0.45)),
                    water=0.0, water_rgb=(0.05, 0.22, 0.30) if key == "monsoon_sea" else (0.03, 0.10, 0.22),
                    ramp=SEABED, props=[("rocks", (0.3, 0.3), 3)], waves=0.01)
    raise KeyError(key)


REALMS = ["dunes", "rivers", "salt_flats", "cedar_highlands", "spice_straits", "silk_terraces",
          "coral_archipelago", "steppe", "pearl_gulf", "iron_mountains", "monsoon_sea",
          "canyon_citadels", "obsidian_passes", "storm_cape", "frost_peaks", "deep_ocean"]


# ── Construction ───────────────────────────────────────────────────────────
def ramp_color(stops, h):
    if h <= stops[0][0]:
        return stops[0][1]
    for (h0, c0), (h1, c1) in zip(stops, stops[1:]):
        if h <= h1:
            t = (h - h0) / max(1e-6, h1 - h0)
            return tuple(a + (b - a) * t for a, b in zip(c0, c1))
    return stops[-1][1]


def vertex_mat(name):
    mat, nt, bsdf = cb._principled(name)
    attr = nt.nodes.new("ShaderNodeAttribute")
    attr.attribute_name = "col"
    nt.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    cb._set(bsdf, "Roughness", 0.85)
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = 90.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.12
    nt.links.new(n.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def terrain(spec, res=150):
    mesh = bpy.data.meshes.new("terrain")
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=res, y_segments=res, size=R)
    for v in [v for v in bm.verts if math.hypot(v.co.x, v.co.y) > R]:
        bm.verts.remove(v)
    # Skirt: drop boundary verts to the plinth so the model reads as a carved block.
    for v in bm.verts:
        # The carved block: everything sits on the land datum at the rim.
        v.co.z = TOP + VS * (BASE + spec["h"](v.co.x, v.co.y))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("terrain", mesh)
    bpy.context.collection.objects.link(obj)
    col = mesh.color_attributes.new("col", "FLOAT_COLOR", "POINT")
    for i, v in enumerate(mesh.vertices):
        h = (v.co.z - TOP) / VS - BASE
        c = ramp_color(spec["ramp"], h)
        jit = 0.04 * noise.noise(Vector((v.co.x * 30, v.co.y * 30, 1)))
        col.data[i].color = (max(0, c[0] + jit), max(0, c[1] + jit), max(0, c[2] + jit), 1)
    for p in mesh.polygons:
        p.use_smooth = True
    cb.assign(obj, vertex_mat("terrain"))
    return obj


def water(spec):
    if spec.get("water") is None:
        return
    lvl = TOP + VS * (BASE + spec["water"])
    bpy.ops.mesh.primitive_circle_add(vertices=128, radius=R - 0.005, fill_type="NGON", location=(0, 0, lvl))
    w = bpy.context.active_object
    w.name = "water"
    if spec.get("waves"):
        m = w.modifiers.new("sub", "SUBSURF")
        m.subdivision_type = "SIMPLE"
        m.levels = m.render_levels = 6
        tex = bpy.data.textures.new("waves", "CLOUDS")
        tex.noise_scale = 0.18
        d = w.modifiers.new("disp", "DISPLACE")
        d.texture = tex
        d.strength = spec["waves"]
    mat, nt, bsdf = cb._principled("water")
    cb._set(bsdf, "Base Color", (*spec["water_rgb"], 1))
    cb._set(bsdf, "Roughness", 0.22)
    cb._set(bsdf, "Coat Weight", 0.35)
    cb._set(bsdf, "Coat Roughness", 0.12)
    cb.assign(w, mat)


def ground_at(obj, x, y):
    """Terrain height under (x, y) by ray cast."""
    hit, loc, *_ = obj.ray_cast(Vector((x, y, 3)), Vector((0, 0, -1)))
    return loc.z if hit else TOP


def props(spec, terr, mats, seed):
    rnd = random.Random(seed)
    wl = TOP + VS * (BASE + (spec["water"] if spec.get("water") is not None else -9))

    def spot(cx, cy, spread):
        for _ in range(40):
            x, y = cx + rnd.uniform(-spread, spread), cy + rnd.uniform(-spread, spread)
            if math.hypot(x, y) < R - 0.12:
                z = ground_at(terr, x, y)
                if z > wl + 0.01:
                    return x, y, z
        return None

    for p in spec["props"]:
        kind, (cx, cy), n = p[0], p[1], (p[2] if len(p) > 2 else 1)
        for _ in range(n if kind not in ("road", "bridge") else 1):
            spread = 0.0 if n == 1 else (0.7 if kind in ("cedars", "palms", "rocks") else 0.18)
            at = spot(cx, cy, spread) if kind not in ("road", "bridge") else (0, 0, TOP)
            if at is None:
                continue
            x, y, z = at
            if kind in ("trees", "cedars"):
                h = rnd.uniform(0.07, 0.12)
                cb.assign(cb.cylinder("trunk", 0.008, h * .5, (x, y, z + h * .25), verts=8), mats["wood"])
                bpy.ops.mesh.primitive_cone_add(radius1=h * (0.32 if kind == "cedars" else 0.45), depth=h, location=(x, y, z + h * 0.8), vertices=10)
                cb.assign(bpy.context.active_object, mats["leaf"])
            elif kind == "palms":
                h = rnd.uniform(0.06, 0.09)
                cb.assign(cb.cylinder("trunk", 0.006, h, (x, y, z + h / 2), verts=8), mats["wood"])
                cb.assign(cb.sphere("crown", 0.03, (x, y, z + h), scale=(1.4, 1.4, .45)), mats["leaf"])
            elif kind in ("houses", "yurts"):
                if kind == "yurts":
                    cb.assign(cb.cylinder("yurt", 0.03, 0.03, (x, y, z + 0.015), verts=16), mats["felt"])
                    bpy.ops.mesh.primitive_cone_add(radius1=0.032, depth=0.02, location=(x, y, z + 0.04), vertices=16)
                    cb.assign(bpy.context.active_object, mats["felt"])
                else:
                    sx, sy = rnd.uniform(.04, .06), rnd.uniform(.035, .05)
                    cb.assign(cb.box("house", (sx, sy, 0.04), (x, y, z + 0.02), (0, 0, rnd.uniform(0, 3))), mats["plaster"])
            elif kind in ("tower", "fort", "forge"):
                if kind == "fort":
                    cb.assign(cb.box("keep", (0.16, 0.16, 0.06), (x, y, z + 0.03)), mats["stone"])
                    for dx in (-0.08, 0.08):
                        for dy in (-0.08, 0.08):
                            cb.assign(cb.cylinder("t", 0.022, 0.1, (x + dx, y + dy, z + 0.05), verts=16), mats["stone"])
                elif kind == "forge":
                    cb.assign(cb.box("hall", (0.14, 0.08, 0.05), (x, y, z + 0.025)), mats["stone"])
                    cb.assign(cb.cylinder("chimney", 0.014, 0.12, (x + 0.05, y, z + 0.08), verts=12), mats["brick"])
                else:
                    cb.assign(cb.cylinder("tower", 0.025, 0.16, (x, y, z + 0.08), verts=20), mats["stone"])
                    cb.assign(cb.cylinder("cap", 0.032, 0.012, (x, y, z + 0.165), verts=20), mats["brass"])
            elif kind == "rocks":
                r = rnd.uniform(0.02, 0.05)
                o = cb.sphere("rock", r, (x, y, z), scale=(1, rnd.uniform(.6, 1), rnd.uniform(.5, 1.2)))
                cb.assign(o, mats["stone"])
            elif kind == "road":
                pts = [(t, 0.1 * math.sin(t * 3)) for t in [i / 20 * 1.6 - 0.8 for i in range(21)]]
                for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
                    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
                    cb.assign(cb.box("road", (math.hypot(x1 - x0, y1 - y0) + .005, 0.03, 0.004),
                                     (mx, my, ground_at(terr, mx, my) + 0.002), (0, 0, math.atan2(y1 - y0, x1 - x0))), mats["paving"])
            elif kind == "bridge":
                cb.assign(cb.box("bridge", (0.06, 0.26, 0.02), (0, 0, TOP + VS * 0.05)), mats["stone"])


def plinth(mats):
    base = cb.lathe("plinth", [(0, 0), (1.04, 0), (1.06, 0.02), (1.04, 0.05), (1.0, 0.07),
                               (0.99, TOP - 0.01), (0.97, TOP), (0, TOP)], steps=96)
    cb.assign(base, mats["walnut"])
    cb.assign(cb.torus("rim", 1.0, 0.012, (0, 0, 0.075)), mats["brass"])
    # The carved block's side wall up to the terrain edge.
    wall = cb.lathe("skirt", [(R + 0.012, TOP - 0.005), (R + 0.012, TOP + VS * BASE + 0.004), (R, TOP + VS * BASE + 0.004)], steps=128)
    cb.assign(wall, mats["walnut"])


def materials():
    return {
        "walnut": cb.wood("walnut", (0.12, 0.06, 0.03), (0.30, 0.17, 0.08)),
        "brass": cb.metal("brass", (0.86, 0.62, 0.28), 0.25),
        "wood": cb.solid("trunk", (0.30, 0.18, 0.09), 0.7),
        "leaf": cb.solid("leaf", (0.16, 0.30, 0.12), 0.6),
        "felt": cb.solid("felt", (0.85, 0.80, 0.70), 0.9),
        "plaster": cb.solid("plaster", (0.88, 0.80, 0.66), 0.8),
        "stone": cb.solid("stone", (0.70, 0.62, 0.50), 0.75),
        "brick": cb.solid("brick", (0.52, 0.26, 0.16), 0.8),
        "paving": cb.solid("paving", (0.58, 0.52, 0.44), 0.8),
    }


def bake(key, size, samples):
    cb.reset_scene(size, samples)
    spec = realm(key)
    mats = materials()
    plinth(mats)
    terr = terrain(spec)
    water(spec)
    bpy.context.view_layer.update()
    before = set(bpy.data.objects)
    props(spec, terr, mats, sum(map(ord, key)))
    for o in set(bpy.data.objects) - before:
        if o.name.startswith(("road", "bridge")):
            continue
        # Props read at icon size only when chunky: scale about their base.
        base = Vector((o.location.x, o.location.y, ground_at(terr, o.location.x, o.location.y)))
        o.location = base + (o.location - base) * 1.4
        o.scale = o.scale * 1.4
    cb.studio(target_height=1.2)
    cb.frame(elevation_deg=48, azimuth_deg=-24, lens=70, margin=0.86)
    cb.render(os.path.join(cb.OUT, "realms", f"{key}.png"))


if __name__ == "__main__":
    picks = [a for a in cb.args() if not a.startswith("--") and not a.isdigit()]
    keys = picks[0].split(",") if picks else REALMS
    for k in keys:
        bake(k, int(opt("--size", 384)), int(opt("--samples", 48)))
