"""Caravan wagons, convoy ships and buildings (as architectural maquettes)."""
import math

import bands as B
import cabinet as cb
import goods
import kit as K

UP = "upright"


def _wheel(loc, r, band, spokes=8):
    wood, metal = B.mat("wood", band), B.mat("metal", band)
    objs = [cb.assign(cb.torus("rim", r, r * 0.1, loc=loc, rot=(math.radians(90), 0, 0)), wood),
            cb.assign(cb.cylinder("hub", r * 0.2, r * 0.4, loc=loc, rot=(math.radians(90), 0, 0)), wood)]
    if band >= 3:
        objs.append(cb.assign(cb.torus("tyre", r * 1.02, r * 0.05, loc=loc, rot=(math.radians(90), 0, 0)), metal))
    for k in range(spokes):
        a = k * math.tau / spokes
        objs.append(cb.assign(K.tube(f"sp{k}", [(loc[0], loc[1], loc[2]), (loc[0] + math.cos(a) * r, loc[1], loc[2] + math.sin(a) * r)], r * 0.06), wood))
    return objs


def wagon(kind, band):
    wood, tr = B.mat("wood", band), B.trim(band)
    big = kind in ("covered_wagon", "reinforced_wagon")
    L = 1.1 if big else 0.8 if kind == "ox_cart" else 0.6
    r = 0.22 if big else 0.25
    z = r + 0.05
    objs = [cb.assign(cb.bevel(cb.box("bed", (L, 0.5, 0.06), loc=(0, 0, z)), 0.01), wood)]
    for y in (-0.25, 0.25):
        objs.append(cb.assign(cb.box("side", (L, 0.03, 0.16), loc=(0, y, z + 0.1)), wood))
    for y in (-0.3, 0.3):
        xs = (-L * 0.32, L * 0.32) if big else (0.0,)
        for x in xs:
            objs += _wheel((x, y, r), r, band)
    objs.append(cb.assign(cb.cylinder("tongue", 0.02, 0.7, loc=(L / 2 + 0.3, 0, z - 0.05), rot=(0, math.radians(80), 0)), wood))
    if kind == "covered_wagon":
        cover = cb.lathe("tilt", [(0.26, 0), (0.24, 0.12), (0.17, 0.24), (0.0, 0.28)], angle=math.pi, start=0)
        cover.rotation_euler = (math.radians(90), 0, 0)
        cover.scale = (1, 1, L * 1.8)
        cover.location = (-L / 2 + 0.02, 0, z + 0.03)
        cover.rotation_euler = (0, math.radians(90), 0)
        objs.append(cb.assign(cover, B.mat("textile", band)))
    if kind == "reinforced_wagon":
        for x in (-L / 3, 0, L / 3):
            objs.append(cb.assign(cb.box("strap", (0.04, 0.54, 0.18), loc=(x, 0, z + 0.1)), B.mat("metal", band)))
        objs += K.rivets(tr, [(x, y, z + 0.16) for x in (-L / 3, 0, L / 3) for y in (-0.27, 0.27)], 0.014)
        crates = [cb.assign(cb.bevel(cb.box(f"c{k}", (0.26, 0.24, 0.2), loc=(-L / 3 + k * 0.32, 0, z + 0.14)), 0.01), B.mat("wood", 2)) for k in range(3)]
        objs += crates
    elif kind in ("ox_cart", "handcart"):
        objs.append(cb.assign(goods.lump("load", 0.2, strength=0.2, scale=(1.2, 0.9, 0.6)), B.mat("textile", 1)))
        objs[-1].location = (0, 0, z + 0.1)
    K.group(objs, rot=(0, 0, math.radians(-25)))
    return objs, UP


def ship(kind, band):
    spec = {"trading_dhow": dict(length=1.0, beam=0.26, sails=1), "baghlah_merchant": dict(length=1.2, beam=0.32, sails=2),
            "boom_ship": dict(length=1.3, beam=0.3, sails=2), "ocean_trader": dict(length=1.5, beam=0.36, sails=3)}[kind]
    sails = spec.pop("sails")
    objs, _ = goods.hull(band, mast=False, **spec)
    wood, cloth = B.mat("wood", band), B.named("sail", lambda: cb.cloth("sail", (0.82, 0.74, 0.58), 0.4))
    L = spec["length"]
    for k in range(sails):
        x = -L * 0.25 + k * (L * 0.5 / max(1, sails - 1)) if sails > 1 else 0.05
        h = 0.95 - k * 0.12
        objs.append(cb.assign(cb.cylinder(f"mast{k}", 0.016, h, loc=(x, 0, 0.3 + h / 2)), wood))
        # Lateen sail: yard from the low forward tack to the high aft peak, clew near the deck aft.
        tri = K.outline(f"sail{k}", [(x + 0.38, 0.42), (x - 0.34, 0.3 + h), (x - 0.22, 0.4)], 0.01, 0.0)
        objs.append(cb.assign(K.tube(f"lateen{k}", [(x + 0.42, -0.0, 0.4), (x - 0.38, 0.0, 0.32 + h)], 0.012), wood))
        objs.append(cb.assign(tri, cloth))
    objs.append(cb.assign(cb.bevel(cb.box("poop", (0.22, spec["beam"] * 1.4, 0.1), loc=(-L * 0.42, 0, 0.42)), 0.01), wood))
    K.group(objs, rot=(0, 0, math.radians(-20)))
    return objs, UP


def structure(kind, band):
    stone = B.mat("stone", band)
    wood, tr = B.mat("wood", band), B.trim(band)
    plinth = cb.assign(cb.bevel(cb.box("plinth", (1.1, 0.7, 0.05), loc=(0, 0, 0.025)), 0.01), B.named("plinth", lambda: cb.wood("plinth", (0.08, 0.04, 0.02), (0.22, 0.12, 0.06))))
    objs = [plinth]
    if kind in ("wall_section", "watchtower"):
        objs.append(cb.assign(cb.box("wall", (1.0, 0.18, 0.4), loc=(0, 0, 0.25)), stone))
        for k in range(7):
            objs.append(cb.assign(cb.box(f"merlon{k}", (0.1, 0.2, 0.1), loc=(-0.45 + k * 0.15, 0, 0.5)), stone))
        if kind == "watchtower":
            objs.append(cb.assign(cb.cylinder("tower", 0.2, 0.8, loc=(0.35, 0.1, 0.45)), stone))
            objs.append(cb.assign(cb.lathe("roof", [(0, 1.15), (0.24, 0.85), (0, 0.85)]), B.mat("ceramic", band)))
            objs[-1].location = (0.35, 0.1, 0)
    elif kind == "qanat_section":
        for x in (-0.35, 0.0, 0.35):
            objs.append(cb.assign(cb.lathe("shaft", [(0.12, 0.05), (0.14, 0.05), (0.14, 0.2), (0.12, 0.2)]), stone))
            objs[-1].location.x = x
        objs.append(cb.assign(cb.box("channel", (1.0, 0.12, 0.04), loc=(0, -0.25, 0.07)), B.mat("ceramic", band)))
        objs.append(cb.assign(cb.box("water", (0.98, 0.08, 0.02), loc=(0, -0.25, 0.09)), B.mat("glass", 3)))
    elif kind == "noria":
        objs += goods.component("wheel", band)[0]
        objs[-1].parent.location = (0, 0, 0.5)
        objs.append(cb.assign(cb.box("trough", (0.8, 0.14, 0.06), loc=(0, -0.3, 0.1)), wood))
    elif kind in ("bridge_span", "viaduct"):
        arches = 1 if kind == "bridge_span" else 3
        w = 1.0 / arches
        for k in range(arches):
            cx = -0.5 + w * (k + 0.5)
            ring = cb.lathe("arch", [(w * 0.32, 0), (w * 0.5, 0)], angle=math.pi, start=0, steps=24)
            ring.rotation_euler = (math.radians(90), 0, 0)
            ring.location = (cx, 0, 0.3 if kind == "viaduct" else 0.05)
            ring.modifiers.new("t", "SOLIDIFY").thickness = 0.25
            objs.append(cb.assign(ring, stone))
            if kind == "viaduct":
                objs.append(cb.assign(cb.box(f"pier{k}", (0.08, 0.25, 0.3), loc=(cx - w * 0.41, 0.12, 0.15)), stone))
        top = 0.3 + 0.5 * w if kind == "viaduct" else 0.05 + 0.5 * w
        objs.append(cb.assign(cb.box("deck", (1.05, 0.28, 0.04), loc=(0, 0.12, top)), stone))
    elif kind == "windmill":
        objs.append(cb.assign(cb.lathe("body", [(0, 0.05), (0.26, 0.05), (0.2, 0.75), (0.0, 0.75)]), stone))
        objs.append(cb.assign(cb.lathe("cap", [(0, 0.95), (0.23, 0.75), (0, 0.75)]), wood))
        for k in range(4):
            a = k * math.pi / 2 + 0.3
            blade = cb.box(f"blade{k}", (0.06, 0.02, 0.5), loc=(math.cos(a) * 0.25, -0.26, 0.72 + math.sin(a) * 0.25), rot=(0, -a + math.pi / 2, 0))
            objs.append(cb.assign(blade, B.named("sail", lambda: cb.cloth("sail", (0.82, 0.74, 0.58), 0.4))))
    K.group(objs, rot=(0, 0, math.radians(-22)))
    return objs, UP


def build(family, band):
    if family in ("handcart", "ox_cart", "covered_wagon", "reinforced_wagon"):
        return wagon(family, band)
    if family in ("trading_dhow", "baghlah_merchant", "boom_ship", "ocean_trader"):
        return ship(family, band)
    if family in ("wall_section", "watchtower", "qanat_section", "noria", "bridge_span", "viaduct", "windmill"):
        return structure(family, band)
    return None
