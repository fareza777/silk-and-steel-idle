"""Helms, body armour, vambraces, greaves and weather cloaks — shown on stands, never on figures."""
import math

import bands as B
import cabinet as cb
import kit as K

UPRIGHT = "upright"


def mail(band):
    """Mail: a fine ring texture as bump over the band metal colour."""
    def make():
        m = cb.metal(f"mail{band}", B.METAL[band - 1][0] == "copper" and (0.55, 0.3, 0.18) or (0.4, 0.4, 0.42), 0.45)
        nt = m.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        vor = nt.nodes.new("ShaderNodeTexVoronoi")
        vor.inputs["Scale"].default_value = 140
        vor.feature = "DISTANCE_TO_EDGE"
        bump = nt.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.6
        nt.links.new(vor.outputs["Distance"], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        return m
    return B.named(f"mail{band}", make)


def stand(height=0.9, cross=True):
    wood = B.named("stand_wood", lambda: cb.wood("stand_wood", (0.08, 0.04, 0.02), (0.22, 0.12, 0.06)))
    objs = [cb.assign(cb.lathe("stand_foot", [(0, 0), (0.28, 0), (0.29, 0.03), (0.22, 0.06), (0.06, 0.08), (0, 0.08)]), wood),
            cb.assign(cb.cylinder("stand_post", 0.025, height, loc=(0, 0, height / 2)), wood)]
    if cross:
        objs.append(cb.assign(cb.cylinder("stand_bar", 0.02, 0.62, loc=(0, 0, height - 0.12), rot=(0, math.radians(90), 0)), wood))
    return objs


HELMS = {
    "mail_coif": [(0, 0.62), (0.08, 0.6), (0.14, 0.55), (0.165, 0.46), (0.17, 0.36), (0.2, 0.26), (0.24, 0.2), (0.0, 0.2)],
    "turban_helm": [(0, 0.66), (0.03, 0.64), (0.1, 0.58), (0.14, 0.5), (0.155, 0.42), (0.0, 0.42)],
    "spangenhelm": [(0, 0.7), (0.02, 0.68), (0.08, 0.62), (0.13, 0.54), (0.155, 0.45), (0.16, 0.4), (0.0, 0.4)],
    "kulah_khud": [(0, 0.66), (0.05, 0.62), (0.12, 0.56), (0.155, 0.48), (0.16, 0.42), (0.0, 0.42)],
    "chichak": [(0, 0.68), (0.03, 0.66), (0.1, 0.6), (0.15, 0.52), (0.165, 0.44), (0.2, 0.41), (0.0, 0.41)],
    "aventail_helm": [(0, 0.78), (0.02, 0.76), (0.07, 0.68), (0.12, 0.58), (0.155, 0.48), (0.16, 0.42), (0.0, 0.42)],
}


def helm(kind, band):
    metal, tr = B.mat("metal", band), B.trim(band)
    objs = stand(0.36, cross=False)
    mat = mail(band) if kind == "mail_coif" else metal
    objs.append(cb.assign(cb.lathe("helm", HELMS[kind]), mat))
    top = HELMS[kind][0][1]
    if kind != "mail_coif":
        objs.append(cb.assign(cb.torus("brow", 0.158, 0.012, loc=(0, 0, HELMS[kind][-2][1] + 0.005)), tr))
        objs.append(cb.assign(cb.sphere("finial", 0.02, loc=(0, 0, top + 0.01)), tr))
    if kind in ("kulah_khud", "chichak"):
        spike = cb.lathe("spike", [(0, top + 0.16), (0.012, top + 0.08), (0.02, top), (0, top)])
        objs.append(cb.assign(spike, tr))
    if kind == "kulah_khud":
        objs.append(cb.assign(cb.box("nasal", (0.02, 0.02, 0.26), loc=(0, -0.165, 0.38)), tr))
    if kind in ("kulah_khud", "chichak", "aventail_helm", "turban_helm"):
        curtain = cb.lathe("aventail", [(0.162, 0.43), (0.166, 0.34), (0.172, 0.26), (0.18, 0.2), (0.0, 0.2)])
        objs.append(cb.assign(curtain, mail(band)))
    if kind == "turban_helm":
        for k in range(4):
            objs.append(cb.assign(cb.torus(f"wrap{k}", 0.15 - k * 0.012, 0.03, loc=(0, 0, 0.45 + k * 0.045), rot=(math.radians(6 * (k % 2 * 2 - 1)), 0, 0)), B.mat("textile", band)))
    if kind == "spangenhelm":
        for k in range(6):
            a = k * math.tau / 6
            pts = [(math.cos(a) * r, math.sin(a) * r, z) for r, z in HELMS[kind][2:-1]]
            objs.append(cb.assign(K.tube(f"rib{k}", pts, 0.009), tr))
    if kind == "chichak":
        objs.append(cb.assign(cb.lathe("brim", [(0.165, 0.42), (0.24, 0.39), (0.25, 0.375), (0.165, 0.4)]), tr))
    return objs, UPRIGHT


TORSO = [(0.0, 0.25), (0.19, 0.25), (0.205, 0.32), (0.215, 0.45), (0.225, 0.6), (0.24, 0.7), (0.23, 0.74),
         (0.13, 0.78), (0.08, 0.79), (0.0, 0.79)]


def torso(kind, band):
    metal, tr = B.mat("metal", band), B.trim(band)
    cloth, leather = B.mat("textile", band), B.mat("leather", band)
    objs = stand(0.95)
    if kind in ("gambeson", "kazaghand", "brigandine"):
        body_mat = cloth
    elif kind == "mail_hauberk":
        body_mat = mail(band)
    else:
        body_mat = leather
    body = cb.lathe("torso", TORSO, angle=math.radians(360))
    body.scale = (1.0, 0.72, 1.0)
    objs.append(cb.assign(body, body_mat))
    for side in (-1, 1):
        sl = cb.lathe("sleeve", [(0.07, 0.0), (0.085, 0.12), (0.075, 0.2), (0.0, 0.2)])
        sl.location = (side * 0.25, 0, 0.72)
        sl.rotation_euler = (0, math.radians(180 - 25 * side), 0)
        objs.append(cb.assign(sl, mail(band) if kind in ("mail_hauberk", "kazaghand", "jawshan") else body_mat))
    if kind in ("gambeson", "kazaghand"):
        for z in [0.32 + k * 0.07 for k in range(7)]:
            r = 0.21 + (z - 0.3) * 0.06
            ring = cb.torus("quilt", r, 0.006, loc=(0, 0, z))
            ring.scale = (1, 0.72, 1)
            objs.append(cb.assign(ring, cloth))
    if kind in ("scale_cuirass", "lamellar", "jawshan"):
        rows = 8 if kind == "lamellar" else 10
        for k in range(rows):
            z = 0.3 + k * 0.045
            r = 0.215 + (z - 0.3) * 0.05
            band_o = cb.torus("row", r + 0.01, 0.018, loc=(0, 0, z))
            band_o.scale = (1, 0.74, 0.7)
            objs.append(cb.assign(band_o, metal if k % 2 == 0 or kind != "jawshan" else tr))
    if kind == "brigandine":
        for k in range(30):
            a = -1.2 + (k % 6) * 0.48
            z = 0.33 + (k // 6) * 0.08
            objs.append(cb.assign(cb.sphere(f"r{k}", 0.011, loc=(math.sin(a) * 0.235, -math.cos(a) * 0.17, z)), tr))
    if kind in ("char_aina", "jawshan"):
        for (x, z, w, h) in ((0, 0.5, 0.2, 0.24), (0, 0.3, 0.2, 0.12)) if kind == "char_aina" else ((0, 0.52, 0.16, 0.2),):
            plate = cb.box("plate", (w, 0.02, h), loc=(x, -0.18, z))
            cb.bevel(plate, 0.008)
            objs.append(cb.assign(plate, metal))
            objs.append(cb.assign(cb.torus("plate_rim", w * 0.6, 0.008, loc=(x, -0.192, z), rot=(math.radians(90), 0, 0)), tr))
    objs.append(cb.assign(cb.torus("belt", 0.205, 0.018, loc=(0, 0, 0.34)), leather))
    objs[-1].scale = (1, 0.74, 1)
    return objs, UPRIGHT


def limb_armour(kind, band):
    metal, tr, leather = B.mat("metal", band), B.trim(band), B.mat("leather", band)
    objs = []
    for side in (-1, 1):
        if kind in ("riding_boots",):
            boot = cb.lathe("boot", [(0, 0), (0.07, 0), (0.08, 0.05), (0.075, 0.3), (0.085, 0.42), (0.0, 0.42)])
            foot = cb.box("foot", (0.1, 0.24, 0.07), loc=(0, -0.1, 0.035))
            cb.bevel(foot, 0.03)
            for o in (boot, foot):
                o.location = (o.location.x + side * 0.12, o.location.y, o.location.z)
                objs.append(cb.assign(o, leather))
            continue
        tall = kind in ("mail_chausses", "splint_greaves", "plate_greaves")
        h = 0.5 if tall else 0.32
        mat = mail(band) if kind in ("mail_chausses", "mail_gauntlets") else (leather if kind == "bracers" else metal)
        shell = cb.lathe("shell", [(0.07, 0.0), (0.085, h * 0.5), (0.075, h), (0.0, h)], angle=math.radians(220), start=math.radians(-200))
        shell.modifiers.new("t", "SOLIDIFY").thickness = 0.012
        shell.location = (side * 0.13, 0, 0)
        objs.append(cb.assign(shell, mat))
        if kind in ("splint_greaves", "splinted_vambrace"):
            for k in range(5):
                a = math.radians(-160 + k * 30)
                objs.append(cb.assign(cb.box("splint", (0.02, 0.012, h * 0.9), loc=(side * 0.13 + math.cos(a) * 0.088, math.sin(a) * 0.088, h / 2)), metal))
        for z in (h * 0.15, h * 0.85):
            strap = cb.torus("strap", 0.085, 0.008, loc=(side * 0.13, 0, z))
            objs.append(cb.assign(strap, leather if kind != "bazuband" else tr))
        if kind == "plate_greaves":
            objs.append(cb.assign(cb.sphere("knee", 0.06, loc=(side * 0.13, -0.06, h), scale=(1, 0.6, 0.8)), metal))
    return objs, "high"


def cloak(kind, band):
    cloth = B.mat("textile", band)
    tr = B.trim(band)
    objs = stand(1.0, cross=False)
    drape = cb.lathe("drape", [(0.06, 0.98), (0.17, 0.9), (0.24, 0.7), (0.3, 0.4), (0.34, 0.12), (0.35, 0.06)],
                     angle=math.radians(250), start=math.radians(-35), steps=64)
    drape.modifiers.new("t", "SOLIDIFY").thickness = 0.014
    wave = drape.modifiers.new("folds", "WAVE")
    wave.use_normal = True
    wave.height = 0.018
    wave.width = 0.18
    wave.narrowness = 1.2
    objs.append(cb.assign(drape, cloth))
    hood = cb.lathe("hood", [(0.0, 1.12), (0.08, 1.1), (0.12, 1.02), (0.1, 0.96)], angle=math.radians(200), start=math.radians(-10))
    hood.modifiers.new("t", "SOLIDIFY").thickness = 0.012
    objs.append(cb.assign(hood, cloth))
    objs.append(cb.assign(cb.sphere("clasp", 0.03, loc=(0, -0.11, 0.92)), tr))
    if kind in ("lined_cloak", "fur_cloak"):
        lining = B.named("fur", lambda: cb.cloth("fur", (0.5, 0.42, 0.32), 1.0)) if kind == "fur_cloak" else B.mat("textile", min(6, band + 2))
        trim_o = cb.torus("hem", 0.34, 0.025, loc=(0, 0, 0.08))
        objs.append(cb.assign(trim_o, lining))
    return objs, UPRIGHT


def build(family, band):
    if family in HELMS:
        return helm(family, band)
    if family in ("gambeson", "kazaghand", "mail_hauberk", "scale_cuirass", "lamellar", "brigandine", "char_aina", "jawshan"):
        return torso(family, band)
    if family in ("bracers", "bazuband", "splinted_vambrace", "mail_gauntlets", "riding_boots", "mail_chausses", "splint_greaves", "plate_greaves"):
        return limb_armour(family, band)
    if family in ("felt_cloak", "burnous", "sand_cloak", "oilcloth_cloak", "lined_cloak", "fur_cloak"):
        return cloak(family, band)
    return None
