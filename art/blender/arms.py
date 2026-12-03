"""Weapons, shields, ranged arms and siege/naval attachments."""
import math

import bpy

import bands as B
import cabinet as cb
import kit as K

FLAT, UPRIGHT = "flat", "upright"


def _blade(band, length=1.0, curve=0.16, width=0.075, taper=0.35, flare=0.0, tip=0.82, hilt=0.26,
           guard="bar", pommel="ball", knuckle=False):
    edge, spine = [], []
    n = 44
    for i in range(n + 1):
        t = i / n
        x = length * t
        z = curve * t * t
        w = width * (1 - taper * t)
        if flare and t > 0.7:
            w *= 1 + flare * math.sin((t - 0.7) / 0.3 * math.pi)
        if t > tip:
            w *= max(0.0, (1 - t) / (1 - tip)) ** 0.8
        spine.append((x, z + w * 0.45))
        edge.append((x, z - w * 0.55))
    blade = K.outline("blade", edge + spine[::-1][1:], 0.014, 0.003)
    metal, tr = B.mat("metal", band), B.trim(band)
    grip_mat = B.mat("leather", band)
    objs = [cb.assign(blade, metal)]
    if guard == "bar":
        g = cb.box("guard", (0.035, 0.05, 0.22), loc=(-0.012, 0, 0.0))
    elif guard == "disc":
        g = cb.cylinder("guard", 0.06, 0.02, loc=(-0.012, 0, 0), rot=(0, math.radians(90), 0))
    else:
        g = cb.box("guard", (0.03, 0.05, 0.14), loc=(-0.012, 0, 0.0))
    cb.bevel(g, 0.008)
    objs.append(cb.assign(g, tr))
    grip = cb.cylinder("grip", 0.022, hilt, loc=(-0.03 - hilt / 2, 0, -0.012), rot=(0, math.radians(93), 0))
    objs.append(cb.assign(grip, grip_mat))
    px = -0.03 - hilt
    if pommel == "disc":
        p = cb.cylinder("pommel", 0.05, 0.016, loc=(px - 0.01, 0, -0.02), rot=(0, math.radians(90), 0))
    else:
        p = cb.sphere("pommel", 0.034, loc=(px - 0.01, 0, -0.022), scale=(1.2, 1, 1))
    objs.append(cb.assign(p, tr))
    if knuckle:
        objs.append(cb.assign(K.tube("knuckle", K.arc(px / 2 - 0.01, -0.04, -px / 2 + 0.02, math.pi, 2 * math.pi, 16), 0.008), tr))
    return objs, FLAT


BLADES = {
    "khanjar": dict(length=0.55, curve=0.2, width=0.07, taper=0.5, tip=0.7, hilt=0.18, guard="short"),
    "scimitar": dict(length=1.0, curve=0.16, width=0.075),
    "shamshir": dict(length=1.05, curve=0.3, width=0.06, taper=0.25, tip=0.86),
    "kilij": dict(length=0.98, curve=0.2, width=0.07, flare=0.45, tip=0.88),
    "talwar": dict(length=0.95, curve=0.14, width=0.075, pommel="disc", guard="disc"),
    "sabre": dict(length=0.98, curve=0.12, width=0.065, knuckle=True),
    "broadsword": dict(length=1.0, curve=0.0, width=0.1, taper=0.15, tip=0.9, hilt=0.28),
    "parrying_khanjar": dict(length=0.45, curve=0.12, width=0.06, taper=0.5, tip=0.72, hilt=0.16, guard="bar"),
}


def _hafted(band, head="spear", length=1.5):
    wood = B.mat("wood", band)
    metal, tr = B.mat("metal", band), B.trim(band)
    shaft = cb.cylinder("shaft", 0.02, length, loc=(length / 2, 0, 0), rot=(0, math.radians(90), 0))
    objs = [cb.assign(shaft, wood)]
    for x in (0.1, length - 0.08):
        objs.append(cb.assign(cb.torus("band", 0.022, 0.006, loc=(x, 0, 0), rot=(0, math.radians(90), 0)), tr))
    L = length
    if head in ("spear", "lance"):
        leaf = [(0, -0.0), (0.06, -0.045), (0.2, -0.02), (0.26, 0), (0.2, 0.02), (0.06, 0.045)]
        h = K.outline("head", [(L + x, z) for x, z in leaf], 0.012, 0.003)
        objs.append(cb.assign(h, metal))
        objs.append(cb.assign(cb.cylinder("socket", 0.026, 0.08, loc=(L, 0, 0), rot=(0, math.radians(90), 0)), metal))
        if head == "lance":
            pen = K.outline("pennon", [(L - 0.05, 0.02), (L - 0.35, 0.03), (L - 0.28, 0.1), (L - 0.35, 0.17), (L - 0.05, 0.14)], 0.006, 0.0)
            objs.append(cb.assign(pen, B.mat("textile", band)))
            objs.append(cb.assign(cb.cylinder("vamplate", 0.07, 0.03, loc=(0.35, 0, 0), rot=(0, math.radians(90), 0)), metal))
    elif head == "mace":
        objs.append(cb.assign(cb.sphere("core", 0.08, loc=(L, 0, 0)), metal))
        for k in range(6):
            a = k * math.tau / 6
            f = K.outline(f"flange{k}", [(L - 0.12, 0), (L + 0.1, 0), (L + 0.05, 0.13), (L - 0.09, 0.11)], 0.016, 0.003)
            f.rotation_euler = (a, 0, 0)
            objs.append(cb.assign(f, metal))
    elif head == "axe":
        blade = [(L - 0.05, 0.02), (L - 0.12, 0.08), (L - 0.16, 0.22), (L - 0.0, 0.2), (L + 0.08, 0.24), (L + 0.06, 0.08), (L + 0.02, 0.02)]
        objs.append(cb.assign(K.outline("axe", blade, 0.016, 0.004), metal))
    elif head == "glaive":
        g = [(L - 0.02, -0.02), (L + 0.34, 0.02), (L + 0.42, 0.1), (L + 0.3, 0.07), (L - 0.02, 0.05)]
        objs.append(cb.assign(K.outline("glaive", g, 0.012, 0.003), metal))
    elif head == "halberd":
        axe = [(L - 0.1, 0.02), (L - 0.14, 0.2), (L + 0.08, 0.22), (L + 0.05, 0.02)]
        spike = [(L, -0.015), (L + 0.3, 0), (L, 0.015)]
        hook = [(L - 0.05, -0.02), (L - 0.0, -0.14), (L + 0.03, -0.02)]
        for nm, pts in (("axe", axe), ("spike", spike), ("hook", hook)):
            objs.append(cb.assign(K.outline(nm, pts, 0.014, 0.003), metal))
    elif head == "pick":
        pick = [(L - 0.02, 0.0), (L - 0.0, 0.25), (L + 0.03, 0.0), (L + 0.0, -0.09)]
        objs.append(cb.assign(K.outline("pick", pick, 0.02, 0.004), metal))
    return objs, FLAT


HAFTED = {
    "flanged_mace": dict(head="mace", length=0.75),
    "tabar": dict(head="axe", length=0.9),
    "spear": dict(head="spear", length=1.5),
    "lance": dict(head="lance", length=1.8),
    "glaive": dict(head="glaive", length=1.4),
    "halberd": dict(head="halberd", length=1.5),
    "war_pick": dict(head="pick", length=0.8),
}


LACQUERS = [(0.5, 0.33, 0.08), (0.5, 0.07, 0.04), (0.06, 0.1, 0.32), (0.08, 0.3, 0.24), (0.02, 0.02, 0.02), (0.24, 0.04, 0.22)]


def lacquer(band):
    return B.named(f"lacq{band}", lambda: cb.enamel(f"lacq{band}", LACQUERS[band - 1]))


def _shield(band, kind):
    wood, metal, tr = B.mat("wood", band), B.mat("metal", band), B.trim(band)
    leather = B.mat("leather", band)
    objs = []
    if kind in ("round_shield", "buckler"):
        r = 0.42 if kind == "round_shield" else 0.24
        face = cb.lathe("face", [(0, 0.06 if kind == "buckler" else 0.03), (r * 0.5, 0.04), (r, 0.0), (0, 0.0)])
        objs.append(cb.assign(face, wood if kind == "round_shield" else metal))
        objs.append(cb.assign(cb.torus("rim", r, 0.016), tr))
        objs.append(cb.assign(cb.sphere("boss", r * 0.22, loc=(0, 0, 0.04), scale=(1, 1, 0.6)), tr))
        objs += K.rivets(tr, K.ring_pts(r * 0.82, 0.035, 10))
        if kind == "round_shield":
            for k in range(4):
                a = k * math.pi / 2 + 0.4
                objs.append(cb.assign(K.tube(f"strap{k}", [(math.cos(a) * 0.12, math.sin(a) * 0.12, 0.035), (math.cos(a) * 0.36, math.sin(a) * 0.36, 0.02)], 0.01), leather))
    else:
        if kind == "kite_shield":
            pts = [(0, -0.6), (0.3, 0.1), (0.28, 0.38), (0, 0.46), (-0.28, 0.38), (-0.3, 0.1)]
        elif kind == "tower_shield":
            pts = [(-0.32, -0.55), (0.32, -0.55), (0.34, 0.5), (0, 0.58), (-0.34, 0.5)]
        else:  # pavise
            pts = [(-0.36, -0.5), (0.36, -0.5), (0.34, 0.45), (0.2, 0.55), (-0.2, 0.55), (-0.34, 0.45)]
        # Outline stands in the XZ plane; face, rim and boss share that frame.
        face = K.outline("face", pts, 0.04, 0.012)
        objs.append(cb.assign(face, wood))
        rim = K.tube("rim", [(x, -0.022, z) for x, z in pts], 0.016, closed=True)
        objs.append(cb.assign(rim, tr))
        objs.append(cb.assign(cb.sphere("boss", 0.08, loc=(0, -0.03, 0.05), scale=(1, 0.6, 1.3)), tr))
        objs += K.rivets(tr, [(x * 0.85, -0.025, z * 0.85) for x, z in pts], 0.014)
        inset = K.outline("paint", [(x * 0.72, z * 0.72) for x, z in pts], 0.01, 0.004)
        inset.location = (0, -0.022, 0)
        objs.append(cb.assign(inset, lacquer(band)))
        if kind == "pavise":
            objs.append(cb.assign(cb.box("ridge", (0.09, 0.05, 0.95), loc=(0, -0.03, 0.0)), B.mat("textile", band)))
        for o in (face, rim, inset):
            bend = o.modifiers.new("bend", "SIMPLE_DEFORM")
            bend.deform_method = "BEND"
            bend.deform_axis = "Z"
            bend.angle = math.radians(-30)
        K.group(objs, rot=(math.radians(-12), 0, math.radians(-18)), loc=(0, 0, 0.62))
        return objs, UPRIGHT
    root = K.group(objs, rot=(math.radians(72), 0, math.radians(-18)), loc=(0, 0, 0.5))
    return objs, UPRIGHT


def _bow(band, kind):
    wood, tr, leather = B.mat("wood", band), B.trim(band), B.mat("leather", band)
    string = B.named("string", lambda: cb.solid("string", (0.86, 0.8, 0.66), 0.7))
    objs = []
    if kind in ("short_recurve", "composite_bow", "horse_bow"):
        span = {"short_recurve": 0.75, "composite_bow": 0.95, "horse_bow": 0.8}[kind]
        rec = 0.12 if kind != "short_recurve" else 0.07
        pts = []
        for i in range(31):
            t = i / 30 * 2 - 1
            z = span * t
            x = 0.16 * (1 - t * t) - rec * (abs(t) ** 6) * 1.6
            pts.append((x, 0, z))
        objs.append(cb.assign(K.tube("limb", pts, 0.03), wood))
        objs.append(cb.assign(K.tube("grip", [(0.16, 0, -0.08), (0.16, 0, 0.08)], 0.028), leather))
        objs.append(cb.assign(K.tube("string", [pts[0], pts[-1]], 0.004), string))
        for e in (pts[0], pts[-1]):
            objs.append(cb.assign(cb.sphere("nock", 0.018, loc=e), tr))
    elif kind in ("crossbow", "arbalest"):
        big = kind == "arbalest"
        stock = cb.box("stock", (0.9, 0.06, 0.08), loc=(-0.3, 0, 0))
        cb.bevel(stock, 0.01)
        objs.append(cb.assign(stock, wood))
        prod = [(0.12 - 0.08 * (t * t), (t) * (0.55 if big else 0.42), 0.0) for t in [i / 15 * 2 - 1 for i in range(16)]]
        objs.append(cb.assign(K.tube("prod", prod, 0.025 if big else 0.02), B.mat("metal", band) if big else wood))
        objs.append(cb.assign(K.tube("string", [prod[0], (-0.12, 0, 0.03), prod[-1]], 0.004), string))
        objs.append(cb.assign(cb.box("nut", (0.05, 0.05, 0.05), loc=(-0.12, 0, 0.06)), tr))
        if big:
            objs.append(cb.assign(cb.torus("stirrup", 0.08, 0.012, loc=(0.2, 0, 0), rot=(0, math.radians(90), 0)), tr))
        K.group(objs, rot=(0, 0, math.radians(30)), loc=(0, 0, 0.06))
        return objs, FLAT
    else:  # javelins
        for k, off in enumerate((-0.06, 0, 0.06)):
            objs.append(cb.assign(cb.cylinder(f"jav{k}", 0.014, 1.1, loc=(0.55, off, k * 0.03), rot=(0, math.radians(90), 0)), wood))
            tip = bpy.ops.mesh.primitive_cone_add(radius1=0.03, depth=0.16, location=(1.18, off, k * 0.03), rotation=(0, math.radians(90), 0), vertices=4)
            objs.append(cb.assign(bpy.context.active_object, B.mat("metal", band)))
        objs.append(cb.assign(cb.torus("tie", 0.1, 0.014, loc=(0.45, 0, 0.03), rot=(0, math.radians(90), 0)), leather))
        return objs, FLAT
    K.group(objs, rot=(math.radians(90), 0, math.radians(-30)), loc=(0, 0, 0.05))
    return objs, FLAT


def _attachment(band, kind):
    wood, metal, tr = B.mat("wood", band), B.mat("metal", band), B.trim(band)
    rope = B.named("rope", lambda: cb.solid("rope", (0.55, 0.45, 0.3), 0.85))
    objs = []
    if kind == "mantlet":
        for k in range(7):
            objs.append(cb.assign(cb.box(f"plank{k}", (0.1, 0.05, 0.9), loc=(-0.33 + k * 0.11, 0, 0.45)), wood))
        objs.append(cb.assign(cb.box("brace", (0.78, 0.06, 0.06), loc=(0, 0.03, 0.7)), tr))
        objs.append(cb.assign(cb.box("brace2", (0.78, 0.06, 0.06), loc=(0, 0.03, 0.2)), tr))
        objs.append(cb.assign(cb.box("leg", (0.06, 0.6, 0.06), loc=(0, 0.3, 0.3), rot=(math.radians(-50), 0, 0)), wood))
    elif kind == "scaling_ladders":
        for k, off in enumerate((-0.2, 0.2)):
            objs.append(cb.assign(cb.box(f"rail{k}", (0.05, 0.05, 1.4), loc=(off, 0, 0.7)), wood))
        for k in range(9):
            objs.append(cb.assign(cb.cylinder(f"rung{k}", 0.018, 0.42, loc=(0, 0, 0.12 + k * 0.15), rot=(0, math.radians(90), 0)), wood))
        objs.append(cb.assign(K.tube("lash", K.arc(0, 1.3, 0.22, 0, math.pi, 12), 0.012), rope))
        K.group(objs, rot=(math.radians(-25), 0, math.radians(20)))
    elif kind == "ram_head":
        objs.append(cb.assign(cb.lathe("ram", [(0, 0), (0.18, 0.0), (0.2, 0.3), (0.16, 0.55), (0.06, 0.68), (0, 0.7)]), metal))
        for z in (0.08, 0.2):
            objs.append(cb.assign(cb.torus("band", 0.2, 0.018, loc=(0, 0, z)), tr))
        objs.append(cb.assign(cb.cylinder("beam", 0.15, 0.5, loc=(0, 0, -0.25)), wood))
    elif kind in ("ballista_mount", "swivel_crossbow"):
        big = kind == "ballista_mount"
        objs.append(cb.assign(cb.cylinder("post", 0.05, 0.5, loc=(0, 0, 0.25)), wood))
        objs.append(cb.assign(cb.lathe("foot", [(0, 0), (0.3, 0), (0.3, 0.06), (0.08, 0.1), (0, 0.1)]), wood))
        stock = cb.box("stock", (0.9 if big else 0.6, 0.1, 0.08), loc=(0.1, 0, 0.55))
        objs.append(cb.assign(stock, wood))
        span = 0.5 if big else 0.32
        prod = [(0.45 - 0.08 * t * t, t * span, 0.58) for t in [i / 12 * 2 - 1 for i in range(13)]]
        objs.append(cb.assign(K.tube("arms", prod, 0.03 if big else 0.02), wood))
        objs.append(cb.assign(K.tube("string", [prod[0], (0.0, 0, 0.6), prod[-1]], 0.005), rope))
        objs.append(cb.assign(cb.cylinder("winch", 0.04, 0.24, loc=(-0.3, 0, 0.55), rot=(math.radians(90), 0, 0)), tr))
    else:  # grapple boom
        objs.append(cb.assign(cb.cylinder("boom", 0.03, 1.3, loc=(0.65, 0, 0.3), rot=(0, math.radians(80), 0)), wood))
        for k in range(4):
            a = k * math.pi / 2
            hook = K.arc(1.3, 0.4, 0.09, math.pi, math.pi * 1.9, 10)
            hook = [(x, math.cos(a) * 0.0 + y, z) for x, y, z in hook]
            h = K.tube(f"hook{k}", hook, 0.012)
            h.rotation_euler = (a, 0, 0)
            objs.append(cb.assign(h, metal))
        objs.append(cb.assign(K.tube("line", [(1.25, 0, 0.42), (0.9, 0.2, 0.1), (0.3, 0.3, 0.02)], 0.01), rope))
    return objs, UPRIGHT


def build(family, band):
    if family in BLADES:
        return _blade(band, **BLADES[family])
    if family in HAFTED:
        return _hafted(band, **HAFTED[family])
    if family in ("buckler", "round_shield", "kite_shield", "tower_shield", "pavise"):
        return _shield(band, family)
    if family in ("short_recurve", "composite_bow", "horse_bow", "crossbow", "arbalest", "javelins"):
        return _bow(band, family)
    if family in ("mantlet", "scaling_ladders", "ram_head", "ballista_mount", "grapple_boom", "swivel_crossbow"):
        return _attachment(band, family)
    return None
