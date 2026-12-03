"""Expedition pieces: faction miniatures, captains, commanders, warlords,
fortifications and ships. Faceless by construction."""
import math

import arms
import bands as B
import cabinet as cb
import goods
import kit as K
import pieces

UP = "upright"

FACTIONS = {
    # base wood, body wood band, trim band, enamel, cloak
    "redSandRaiders": ("walnut", 2, 3, (0.5, 0.06, 0.04), (0.45, 0.16, 0.06)),
    "ironPassClan": ("ebony", 3, 2, (0.08, 0.12, 0.24), (0.18, 0.2, 0.24)),
    "steppeHorseLords": ("cedar", 1, 1, (0.04, 0.28, 0.26), (0.34, 0.24, 0.12)),
    "blackBannerSyndicate": ("ebony", 6, 5, (0.02, 0.02, 0.02), (0.06, 0.05, 0.05)),
    "highlandSiegeMasters": ("walnut", 4, 1, (0.5, 0.33, 0.06), (0.36, 0.26, 0.1)),
    "monsoonSeaCorsairs": ("cedar", 4, 3, (0.03, 0.25, 0.35), (0.5, 0.1, 0.05)),
    "armadaBlockadeFleet": ("ebony", 5, 6, (0.05, 0.08, 0.3), (0.06, 0.1, 0.32)),
    "player": ("walnut", 2, 4, (0.04, 0.3, 0.22), (0.05, 0.28, 0.22)),
}


def _mats(faction):
    base, body_band, trim_band, enamel, cloak = FACTIONS[faction]
    lib = {"walnut": B.mat("wood", 3), "ebony": B.mat("wood", 6), "cedar": B.mat("wood", 4)}
    return dict(
        base=lib[base],
        body=B.mat("wood", body_band),
        trim=B.trim(trim_band),
        metal=B.mat("metal", min(6, trim_band + 2)),
        enamel=B.named(f"en_{faction}", lambda: cb.enamel(f"en_{faction}", enamel)),
        cloak=B.named(f"cl_{faction}", lambda: cb.cloth(f"cl_{faction}", cloak)),
        mail=B.named("u_mail", lambda: cb.metal("u_mail", (0.36, 0.36, 0.38), 0.45)),
    )


def _held(objs, loc, rot, scale):
    g = K.group(objs, loc=loc, rot=rot, scale=scale)
    return objs


def _prop(role, m, medic=False):
    """Role prop beside the piece, built from the arms builders."""
    band = 4
    if role == "vanguard":
        return []  # shield + spear handled by pieces.token
    if medic:
        bag = goods.supply("bandages", band)[0]
        K.group(bag, loc=(0.3, -0.3, 0.12), scale=0.8)
        satchel = cb.assign(cb.bevel(cb.box("satchel", (0.22, 0.1, 0.2), loc=(-0.05, -0.27, 0.36)), 0.04), B.mat("leather", 4))
        leaf = cb.assign(cb.sphere("herb", 0.05, loc=(-0.05, -0.33, 0.38), scale=(1.4, 0.3, 0.8)),
                         B.named("herbleaf", lambda: cb.solid("herbleaf", (0.1, 0.3, 0.06), 0.5)))
        return bag + [satchel, leaf]
    if role == "skirmisher":
        o, _ = arms._blade(band, **arms.BLADES["scimitar"])
        K.group(o, loc=(0.2, -0.3, 0.32), rot=(0, math.radians(-62), math.radians(25)), scale=0.85)
        return o
    if role == "polearm":
        o, _ = arms._hafted(band, head="halberd", length=1.5)
        K.group(o, loc=(0.26, -0.04, 0.1), rot=(0, math.radians(-88), 0), scale=0.78)
        return o
    if role == "archer":
        o, _ = arms._bow(band, "composite_bow")
        o[0].parent.location = (0.3, -0.22, 0.6)
        o[0].parent.rotation_euler = (math.radians(90), 0, math.radians(-55))
        o[0].parent.scale = (0.72, 0.72, 0.72)
        return o
    if role == "cavalry":
        o, _ = arms._hafted(band, head="lance", length=1.8)
        K.group(o, loc=(0.27, -0.06, 0.1), rot=(0, math.radians(-80), 0), scale=0.7)
        cloth = cb.lathe("caparison", [(0.5, 0.0), (0.53, 0.06), (0.5, 0.12)], angle=math.radians(200), start=math.radians(80))
        cloth.scale = (1.25, 0.9, 1)
        return o + [cb.assign(cloth, m["cloak"])]
    return []


def _ship_piece(m, scale=0.62, sail=True):
    objs, _ = goods.hull(4, length=1.0, beam=0.26, mast=False)
    for o in objs:
        if o.name.startswith("cradle"):
            o.hide_render = True
    if sail:
        objs.append(cb.assign(cb.cylinder("mast", 0.015, 0.8, loc=(0.05, 0, 0.6)), m["body"]))
        tri = K.outline("sail", [(0.42, 0.38), (-0.3, 1.0), (-0.2, 0.36)], 0.01, 0)
        objs.append(cb.assign(tri, m["enamel"]))
    K.group(objs, loc=(0, 0, 0.12), scale=scale)
    stand = cb.assign(cb.lathe("stand", pieces.BASE_PROFILE), m["base"])
    ring = cb.assign(cb.torus("ring", 0.488, 0.012, loc=(0, 0, 0.045)), m["trim"])
    return objs + [stand, ring]


def _engine_piece(m):
    objs = [cb.assign(cb.lathe("stand", pieces.BASE_PROFILE), m["base"]), cb.assign(cb.torus("ring", 0.488, 0.012, loc=(0, 0, 0.045)), m["trim"])]
    for x in (-0.15, 0.15):
        objs.append(cb.assign(K.tube(f"a{x}", [(x, -0.2, 0.12), (x, 0, 0.7), (x, 0.2, 0.12)], 0.025), m["body"]))
    arm = K.tube("arm", [(0, 0.35, 0.95), (0, -0.25, 0.45)], 0.02)
    objs.append(cb.assign(arm, m["body"]))
    objs.append(cb.assign(cb.cylinder("axle", 0.03, 0.34, loc=(0, 0, 0.7), rot=(0, math.radians(90), 0)), m["metal"]))
    objs.append(cb.assign(cb.bevel(cb.box("weight", (0.14, 0.14, 0.14), loc=(0, -0.22, 0.38)), 0.02), m["metal"]))
    objs.append(cb.assign(cb.torus("sling", 0.04, 0.01, loc=(0, 0.37, 0.92)), B.named("rope", lambda: cb.solid("rope", (0.55, 0.45, 0.3), 0.85))))
    return objs


def unit(entry):
    faction, role, rank = entry["faction"], entry["role"], entry["rank"]
    m = _mats(faction)
    key = entry["key"]
    if key.startswith("fort_"):
        if "harbour" in key:
            objs = [cb.assign(cb.cylinder(f"post{x}", 0.08, 0.7, loc=(x, 0, 0.35)), B.mat("stone", 3)) for x in (-0.5, 0.5)]
            pts = [(-0.5 + i * 0.05, 0, 0.45 - 0.2 * math.sin(i / 20 * math.pi)) for i in range(21)]
            for i, (x, y, z) in enumerate(pts[:-1]):
                objs.append(cb.assign(cb.torus(f"link{i}", 0.03, 0.009, loc=(x, y, z), rot=(0, 0, math.radians(90 * (i % 2)))), B.mat("metal", 3)))
            return objs, UP
        objs = [cb.assign(cb.box("wall", (1.0, 0.25, 0.6), loc=(0, 0, 0.3)), B.mat("stone", 3))]
        gate = cb.box("gate", (0.34, 0.27, 0.42), loc=(0, -0.01, 0.21))
        objs.append(cb.assign(gate, B.mat("wood", 3)))
        objs += K.rivets(B.trim(2), [(x, -0.14, z) for x in (-0.12, 0, 0.12) for z in (0.1, 0.22, 0.34)], 0.015)
        for x in (-0.55, 0.55):
            objs.append(cb.assign(cb.cylinder("tower", 0.16, 0.8, loc=(x, 0, 0.4)), B.mat("stone", 3)))
        return objs, UP
    if entry.get("naval") or role == "vessel":
        objs = _ship_piece(m, 0.75 if rank in ("warlord", "siegeBoss") else 0.62)
        if rank in ("captain", "siegeBoss", "warlord"):
            objs.append(cb.assign(cb.torus("crown_ring", 0.46, 0.02, loc=(0, 0, 0.125)), B.trim(6)))
        return objs, UP
    if role == "siege":
        return _engine_piece(m), UP
    prop_mats = dict(face=m["enamel"], boss=m["trim"], rim=m["trim"], shaft=m["body"], head=m["metal"])
    objs = pieces.token(m["base"], m["body"], m["metal"], m["mail"], m["trim"],
                        prop="vanguard" if role == "vanguard" else None, prop_mats=prop_mats, cloak_mat=m["cloak"])
    objs += _prop(role, m, medic=entry.get("medic", False))
    if rank in ("captain", "siegeBoss", "warlord", "warlordModule"):
        std, _ = goods.flag("command_standard" if rank != "warlordModule" else "signal_pennant", 4)
        K.group(std, loc=(-0.32, 0.18, 0.08), scale=0.75)
        objs += std
    if rank in ("siegeBoss", "warlord"):
        objs.append(cb.assign(cb.torus("gilt_ring", 0.49, 0.02, loc=(0, 0, 0.09)), B.trim(6)))
    return objs, UP


def build_entry(e):
    if "faction" in e:
        return unit(e)
    return None
