"""Everything that is not a weapon or armour: raw goods, refined goods,
components, supplies, trade goods, instruments, emblems, standards, banners,
harness, bags and ship hulls."""
import math
import random

import bmesh
import bpy

import bands as B
import cabinet as cb
import kit as K

UP, FLAT, HIGH = "upright", "flat", "high"


def _m(key, make):
    return B.named(key, make)


def lump(name, r=0.25, seed=1, strength=0.35, scale=(1, 1, 0.7), subdiv=3):
    bpy.ops.mesh.primitive_ico_sphere_add(radius=r, subdivisions=subdiv, location=(0, 0, r * scale[2]))
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    tex = bpy.data.textures.new(f"{name}_tex", "VORONOI")
    tex.noise_scale = 0.35
    d = o.modifiers.new("disp", "DISPLACE")
    d.texture = tex
    d.strength = strength * r
    d.texture_coords = "OBJECT"
    o.location.x += (seed % 7) * 0.0001
    return o


def rock(color, metal_color=None, rough=0.75):
    key = f"rock{color}{metal_color}"
    def make():
        m = cb.solid(key, color, rough)
        if metal_color:
            nt = m.node_tree
            bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            vor = nt.nodes.new("ShaderNodeTexNoise")
            vor.inputs["Scale"].default_value = 9
            ramp = nt.nodes.new("ShaderNodeValToRGB")
            ramp.color_ramp.elements[0].position = 0.58
            ramp.color_ramp.elements[1].position = 0.62
            nt.links.new(vor.outputs["Fac"], ramp.inputs["Fac"])
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.inputs[6].default_value = (*color, 1)
            mix.inputs[7].default_value = (*metal_color, 1)
            nt.links.new(ramp.outputs["Color"], mix.inputs[0])
            nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
            nt.links.new(ramp.outputs["Color"], bsdf.inputs["Metallic"])
        return m
    return _m(key, make)


def gem(name, color, r=0.2, loc=(0, 0, 0.2)):
    bpy.ops.mesh.primitive_ico_sphere_add(radius=r, subdivisions=1, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = (1, 1, 0.75)
    return cb.assign(o, _m(f"gem{color}", lambda: cb.solid(f"gem{color}", color, 0.02, transmission=0.9, ior=1.75)))


def dish(mat, r=0.32):
    return cb.assign(cb.lathe("dish", [(0, 0), (r * 0.6, 0), (r, 0.08), (r * 1.02, 0.1), (r * 0.95, 0.1), (r * 0.6, 0.03), (0, 0.03)]), mat)


def heap(color, r=0.28, z=0.03):
    o = lump("heap", r, strength=0.12, scale=(1, 1, 0.62), subdiv=4)
    o.location.z = z + r * 0.25
    def make():
        m = cb.solid(f"spice{color}", color, 0.9)
        nt = m.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        n = nt.nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = 160
        b = nt.nodes.new("ShaderNodeBump")
        b.inputs["Strength"].default_value = 0.5
        nt.links.new(n.outputs["Fac"], b.inputs["Height"])
        nt.links.new(b.outputs["Normal"], bsdf.inputs["Normal"])
        return m
    return cb.assign(o, _m(f"spice{color}", make))


def parcel(color, tag):
    leaf = _m(f"leaf{color}", lambda: cb.solid(f"leaf{color}", color, 0.6, sheen=0.4))
    twine = _m("twine", lambda: cb.solid("twine", (0.55, 0.42, 0.25), 0.85))
    body = cb.sphere("parcel", 0.2, loc=(0, 0, 0.15), scale=(1.8, 0.9, 0.7))
    objs = [cb.assign(body, leaf)]
    for x in (-0.18, 0.0, 0.18):
        objs.append(cb.assign(cb.torus("tie", 0.14, 0.008, loc=(x, 0, 0.15), rot=(0, math.radians(90), 0)), twine))
    objs.append(cb.assign(cb.box("tag", (0.08, 0.005, 0.1), loc=(0.3, -0.1, 0.1)), cb.enamel(f"tag{tag}", tag)))
    return objs


def crate(color):
    wood = B.mat("wood", 2)
    objs = [cb.assign(cb.box("crate", (0.6, 0.42, 0.32), loc=(0, 0, 0.16)), wood)]
    cb.bevel(objs[0], 0.015)
    cover = lump("cover", 0.3, strength=0.2, scale=(1.05, 0.72, 0.3))
    cover.location.z = 0.32
    objs.append(cb.assign(cover, _m(f"cloth{color}", lambda: cb.cloth(f"cloth{color}", color))))
    for x in (-0.25, 0.25):
        objs.append(cb.assign(cb.box("slat", (0.04, 0.44, 0.34), loc=(x, 0, 0.16)), B.mat("wood", 4)))
    return objs


# ── Raw resources: (kind, colour) per tier ───────────────────────────────
ORES = [(0.25, 0.2, 0.16), (0.3, 0.3, 0.3), (0.28, 0.28, 0.3), (0.4, 0.38, 0.32), (0.35, 0.2, 0.1), (0.4, 0.12, 0.08),
        (0.12, 0.12, 0.13), (0.3, 0.3, 0.33), (0.3, 0.3, 0.34), (0.15, 0.13, 0.12), (0.3, 0.25, 0.32), (0.75, 0.72, 0.65),
        (0.2, 0.18, 0.16), (0.16, 0.16, 0.14), (0.55, 0.25, 0.1), (0.1, 0.1, 0.12), (0.25, 0.24, 0.24), (0.18, 0.16, 0.15)]
VEINS = [(0.85, 0.45, 0.25), (0.75, 0.75, 0.78), (0.6, 0.6, 0.62), (0.7, 0.7, 0.66), (0.5, 0.3, 0.15), (0.6, 0.2, 0.15),
         (0.4, 0.4, 0.42), (0.9, 0.9, 0.92), (0.65, 0.66, 0.7), (0.5, 0.5, 0.55), (0.4, 0.45, 0.8), (1.0, 0.78, 0.3),
         (0.5, 0.5, 0.52), (0.55, 0.6, 0.55), (0.9, 0.45, 0.15), (0.55, 0.55, 0.6), (0.95, 0.95, 0.97), (0.45, 0.45, 0.5)]
QUARRY = {1: ("salt", (0.95, 0.9, 0.88)), 2: ("clay", (0.55, 0.3, 0.18)), 3: ("block", (0.72, 0.55, 0.35)),
          4: ("salt", (0.9, 0.9, 0.95)), 5: ("salt", (0.85, 0.82, 0.7)), 6: ("gem", (0.6, 0.1, 0.06)),
          7: ("gem", (0.8, 0.3, 0.1)), 8: ("gem", (0.6, 0.45, 0.35)), 9: ("gem", (0.08, 0.08, 0.08)),
          10: ("gem", (0.2, 0.7, 0.7)), 11: ("gem", (0.1, 0.15, 0.6)), 12: ("gem", (0.5, 0.05, 0.1)),
          13: ("gem", (0.5, 0.7, 0.15)), 14: ("gem", (0.95, 0.7, 0.3)), 15: ("gem", (0.8, 0.2, 0.4)),
          16: ("gem", (0.1, 0.2, 0.8)), 17: ("gem", (0.85, 0.05, 0.12)), 18: ("gem", (0.05, 0.65, 0.3))}
SPICES = [(0.12, 0.35, 0.08), (0.18, 0.28, 0.08), (0.42, 0.25, 0.06), (0.5, 0.36, 0.12), (0.35, 0.45, 0.12), (0.03, 0.025, 0.02),
          (0.25, 0.1, 0.03), (0.85, 0.42, 0.02), (0.6, 0.42, 0.18), (0.05, 0.04, 0.03), (0.42, 0.15, 0.04), (0.2, 0.4, 0.1),
          (0.22, 0.07, 0.03), (0.38, 0.2, 0.07), (0.7, 0.22, 0.04), (0.12, 0.08, 0.05), (0.85, 0.78, 0.45), (0.65, 0.03, 0.01)]
SILK = {1: ("boll", (0.95, 0.94, 0.9)), 2: ("stalks", (0.6, 0.55, 0.3)), 3: ("stalks", (0.5, 0.48, 0.28)),
        4: ("leaves", (0.2, 0.42, 0.15)), 5: ("cocoon", (0.7, 0.55, 0.3)), 6: ("cocoon", (0.92, 0.88, 0.78)),
        7: ("boll", (0.98, 0.97, 0.93)), 8: ("stalks", (0.75, 0.72, 0.6)), 9: ("cocoon", (0.85, 0.65, 0.25)),
        10: ("cocoon", (0.97, 0.96, 0.92)), 11: ("cocoon", (0.95, 0.75, 0.25)), 12: ("boll", (1, 1, 0.97)),
        13: ("cocoon", (1, 1, 1)), 14: ("cocoon", (0.98, 0.96, 0.9)), 15: ("cocoon", (0.95, 0.92, 0.82)),
        16: ("floss", (0.98, 0.9, 0.75)), 17: ("cocoon", (0.7, 0.85, 0.72)), 18: ("cocoon", (1.0, 0.85, 0.4))}
HUSB = {1: ("jug", None), 2: ("fleece", (0.9, 0.86, 0.76)), 3: ("hide", (0.45, 0.28, 0.15)), 4: ("horn", (0.82, 0.75, 0.6)),
        6: ("fleece", (0.6, 0.45, 0.3)), 7: ("coil", (0.8, 0.72, 0.55)), 9: ("fleece", (0.3, 0.25, 0.2)),
        11: ("fleece", (0.95, 0.93, 0.9)), 14: ("horn", (0.15, 0.13, 0.12))}
TACK = {5: (0.4, 0.32, 0.25), 8: (0.35, 0.22, 0.12), 10: (0.75, 0.6, 0.4), 12: (0.55, 0.4, 0.25), 13: (0.3, 0.18, 0.1),
        15: (0.5, 0.1, 0.06), 16: (0.15, 0.2, 0.35), 17: (0.45, 0.06, 0.05), 18: (0.85, 0.65, 0.2)}
TRAWL = {2: ("sponge", (0.8, 0.62, 0.25)), 5: ("shell", (0.92, 0.88, 0.85)), 7: ("coral", (0.7, 0.06, 0.04)),
         9: ("pearls", (0.95, 0.93, 0.9)), 11: ("coral", (0.06, 0.05, 0.05)), 12: ("pearl", (0.92, 0.9, 0.85)),
         14: ("lump", (0.55, 0.5, 0.45)), 15: ("pearl", (0.98, 0.8, 0.82)), 17: ("pearl", (1.0, 0.97, 0.9)),
         18: ("pearl", (0.12, 0.12, 0.15))}
CATCH = [(0.12, 0.3, 0.06), (0.2, 0.34, 0.05), (0.1, 0.22, 0.08), (0.3, 0.35, 0.05), (0.05, 0.2, 0.18), (0.25, 0.3, 0.04)]


def raw(skill, t):
    band = (t - 1) // 3 + 1
    if skill == "highland_mining":
        o = lump("ore", 0.3, seed=t, strength=0.45)
        objs = [cb.assign(o, rock(ORES[t - 1], VEINS[t - 1]))]
        objs.append(cb.assign(lump("ore2", 0.14, seed=t + 3, strength=0.4), rock(ORES[t - 1], VEINS[t - 1])))
        objs[-1].location = (0.3, -0.15, 0.08)
        return objs, HIGH
    if skill == "desert_quarrying":
        kind, color = QUARRY[t]
        if kind == "gem":
            objs = [gem("g1", color, 0.18, (0, 0, 0.16)), gem("g2", color, 0.1, (0.22, -0.12, 0.09))]
            base = lump("matrix", 0.26, seed=t, strength=0.35, scale=(1.2, 1, 0.45))
            base.location = (-0.05, 0.08, 0.02)
            objs.append(cb.assign(base, rock((0.45, 0.4, 0.35))))
            return objs, HIGH
        if kind == "block":
            b = cb.box("block", (0.5, 0.36, 0.3), loc=(0, 0, 0.15))
            cb.bevel(b, 0.03, 2)
            tex = bpy.data.textures.new("chisel", "CLOUDS")
            tex.noise_scale = 0.08
            b.modifiers.new("sub", "SUBSURF").levels = 3
            d = b.modifiers.new("disp", "DISPLACE")
            d.texture = tex
            d.strength = 0.012
            return [cb.assign(b, rock(color))], HIGH
        o = lump(kind, 0.28, seed=t, strength=0.5 if kind == "salt" else 0.2, subdiv=2 if kind == "salt" else 4)
        return [cb.assign(o, _m(f"q{t}", lambda: cb.solid(f"q{t}", color, 0.3 if kind == "salt" else 0.8, sss=0.2 if kind == "salt" else 0)))], HIGH
    if skill == "forestry":
        wood = B.mat("wood", band)
        bark = _m("bark", lambda: cb.solid("bark", (0.2, 0.14, 0.09), 0.9))
        objs = []
        for k, (x, y, z) in enumerate(((0, 0, 0.13), (0.05, 0.27, 0.13), (0.02, 0.13, 0.36))):
            log = cb.cylinder(f"log{k}", 0.13, 0.75, loc=(x, y, z), rot=(0, math.radians(90), 0))
            cap = cb.cylinder(f"cap{k}", 0.122, 0.77, loc=(x, y, z), rot=(0, math.radians(90), 0))
            objs += [cb.assign(log, bark), cb.assign(cap, wood)]
        return objs, HIGH
    if skill == "silk_farming":
        kind, color = SILK[t]
        mat = _m(f"silk{t}", lambda: cb.cloth(f"silk{t}", color, 1.0))
        basket = _m("basket", lambda: cb.solid("basket", (0.5, 0.36, 0.18), 0.8))
        objs = [cb.assign(cb.lathe("basket", [(0, 0), (0.3, 0), (0.36, 0.12), (0.37, 0.14), (0.34, 0.14), (0.28, 0.03), (0, 0.03)]), basket)]
        if kind == "cocoon":
            rnd = random.Random(t)
            for k in range(7):
                a = rnd.random() * math.tau
                r = rnd.random() * 0.18
                c = cb.sphere(f"c{k}", 0.07, loc=(math.cos(a) * r, math.sin(a) * r, 0.1 + rnd.random() * 0.05), scale=(1.5, 1, 1))
                c.rotation_euler = (0, 0, a)
                objs.append(cb.assign(c, mat))
        elif kind in ("boll", "floss"):
            for k in range(5):
                objs.append(cb.assign(lump(f"b{k}", 0.09, seed=k, strength=0.4, scale=(1, 1, 1), subdiv=3), mat))
                objs[-1].location = ((k % 3 - 1) * 0.14, (k // 3 - 0.5) * 0.14, 0.1)
        elif kind == "leaves":
            for k in range(6):
                leaf = K.outline(f"leaf{k}", [(0, 0), (0.1, 0.06), (0.2, 0), (0.1, -0.06)], 0.006, 0.002)
                leaf.location = (0, 0, 0.06 + k * 0.012)
                leaf.rotation_euler = (math.radians(90), 0, k * 1.1)
                objs.append(cb.assign(leaf, mat))
        else:  # stalks
            for k in range(9):
                objs.append(cb.assign(cb.cylinder(f"s{k}", 0.012, 0.7, loc=((k % 3 - 1) * 0.03, (k // 3 - 1) * 0.03, 0.3), rot=(0, math.radians(80), 0)), mat))
            objs.append(cb.assign(cb.torus("tie", 0.06, 0.012, loc=(0.0, 0, 0.3), rot=(0, math.radians(80), 0)), B.named("twine", lambda: cb.solid("twine", (0.55, 0.42, 0.25), 0.85))))
            objs.pop(0)
        return objs, HIGH
    if skill == "spice_foraging":
        color = SPICES[t - 1]
        objs = [dish(B.mat("metal", 3) if t % 2 else B.mat("ceramic", 2)), heap(color)]
        if t in (11, 15):
            for k in range(3):
                objs.append(cb.assign(cb.cylinder(f"stick{k}", 0.025, 0.4, loc=(0.0, (k - 1) * 0.06, 0.2), rot=(0, math.radians(85), 0.3 * k)), _m(f"spice{color}", lambda: cb.solid(f"spice{color}", color, 0.85))))
        return objs, HIGH
    if skill == "fishing":
        return parcel(CATCH[band - 1], (0.3 + band * 0.1, 0.2, 0.1)), HIGH
    if skill == "husbandry":
        if t in TACK:
            return tack(TACK[t], band), UP
        kind, color = HUSB[t]
        if kind == "jug":
            return [cb.assign(cb.lathe("jug", [(0, 0), (0.15, 0), (0.2, 0.15), (0.17, 0.35), (0.09, 0.45), (0.11, 0.5), (0, 0.5)]), B.mat("ceramic", 2))], UP
        if kind == "horn":
            pts = [(math.sin(i / 10 * 2.2) * 0.3, 0, math.cos(i / 10 * 2.2) * 0.3 - 0.3 + 0.1) for i in range(11)]
            h = K.tube("horn", pts, 0.07)
            h.data.taper_radius_mode = "MULTIPLY"
            return [cb.assign(h, _m(f"horn{color}", lambda: cb.solid(f"horn{color}", color, 0.35, coat=0.4)))], HIGH
        if kind == "hide":
            pts = [(-0.4, -0.2), (-0.3, 0.05), (-0.42, 0.25), (-0.1, 0.22), (0.1, 0.3), (0.38, 0.22), (0.3, -0.02), (0.4, -0.25), (0.1, -0.22), (-0.15, -0.3)]
            h = K.outline("hide", pts, 0.015, 0.006)
            h.rotation_euler = (math.radians(90), 0, 0)
            h.location.z = 0.02
            return [cb.assign(h, B.mat("leather", 2))], HIGH
        if kind == "coil":
            return [cb.assign(K.tube("sinew", [(math.cos(i * 0.4) * (0.2 - i * 0.003), math.sin(i * 0.4) * (0.2 - i * 0.003), 0.02 + i * 0.002) for i in range(60)], 0.012), _m(f"sin{color}", lambda: cb.solid(f"sin{color}", color, 0.6)))], HIGH
        fl = lump("fleece", 0.3, seed=t, strength=0.25, scale=(1.3, 1, 0.5), subdiv=4)
        return [cb.assign(fl, _m(f"fl{color}", lambda: cb.cloth(f"fl{color}", color, 1.0)))], HIGH
    if skill == "trawling":
        if t not in TRAWL:
            return crate(CATCH[band - 1]), HIGH
        kind, color = TRAWL[t]
        m = _m(f"tr{t}", lambda: cb.solid(f"tr{t}", color, 0.15 if "pearl" in kind else 0.6, sss=0.2, coat=0.6 if "pearl" in kind else 0))
        if kind == "coral":
            rnd = random.Random(t)
            objs = []
            for k in range(6):
                a = rnd.random() * math.tau
                pts = [(0, 0, 0)]
                for j in range(1, 5):
                    pts.append((math.cos(a) * j * 0.06, math.sin(a) * j * 0.06, j * 0.1))
                objs.append(cb.assign(K.tube(f"br{k}", pts, 0.025), m))
            return objs, UP
        if kind in ("pearl", "pearls"):
            shell = cb.sphere("shell", 0.3, loc=(0, 0, 0.0), scale=(1, 0.9, 0.25))
            objs = [cb.assign(shell, _m("nacre", lambda: cb.solid("nacre", (0.85, 0.82, 0.85), 0.1, metallic=0.4, coat=0.8)))]
            if kind == "pearl":
                objs.append(cb.assign(cb.sphere("pearl", 0.09, loc=(0, 0, 0.1)), m))
            else:
                for k in range(7):
                    objs.append(cb.assign(cb.sphere(f"p{k}", 0.035, loc=((k % 4 - 1.5) * 0.08, (k // 4 - 0.5) * 0.08, 0.07)), m))
            return objs, HIGH
        if kind == "shell":
            s = cb.sphere("shell", 0.3, loc=(0, 0, 0.0), scale=(1, 0.9, 0.35))
            return [cb.assign(s, m)], HIGH
        return [cb.assign(lump(kind, 0.26, seed=t, strength=0.3, subdiv=4), m)], HIGH
    raise KeyError(skill)


def tack(color, band):
    leather = _m(f"tackl{color}", lambda: cb.leather(f"tackl{color}", color))
    tr = B.trim(band)
    objs = [cb.assign(cb.box("trestle", (0.7, 0.08, 0.08), loc=(0, 0, 0.42)), B.mat("wood", 3))]
    for x in (-0.3, 0.3):
        for y in (-0.15, 0.15):
            objs.append(cb.assign(cb.cylinder("leg", 0.02, 0.46, loc=(x, y * 0.5, 0.21), rot=(math.radians(y * 120), 0, 0)), B.mat("wood", 3)))
    seat = cb.sphere("saddle", 0.26, loc=(0, 0, 0.48), scale=(1.2, 0.85, 0.32))
    objs.append(cb.assign(seat, leather))
    for side in (-1, 1):
        objs.append(cb.assign(K.tube("strap", [(0.05, side * 0.2, 0.46), (0.05, side * 0.24, 0.2)], 0.012), leather))
        objs.append(cb.assign(cb.torus("stirrup", 0.05, 0.01, loc=(0.05, side * 0.24, 0.15), rot=(math.radians(90), 0, 0)), tr))
    objs.append(cb.assign(cb.sphere("pommel", 0.04, loc=(0.27, 0, 0.6)), tr))
    return objs


# ── Refined goods ────────────────────────────────────────────────────────
def refined(line, band):
    if line == "bar":
        objs = []
        for k, (x, y, z) in enumerate(((-0.02, -0.13, 0.0), (0.02, 0.13, 0.0), (0.0, 0.0, 0.1))):
            bar = K.outline(f"bar{k}", [(-0.3, 0), (0.3, 0), (0.24, 0.1), (-0.24, 0.1)], 0.18, 0.012)
            bar.location = (x, y, z)
            bar.rotation_euler = (0, 0, math.radians(90) if k == 2 else 0)
            objs.append(cb.assign(bar, B.mat("metal", band)))
        return objs, HIGH
    if line == "glass":
        return [cb.assign(lump("cullet", 0.22, seed=band, strength=0.35, subdiv=2), B.mat("glass", band)),
                cb.assign(lump("cullet2", 0.12, seed=band + 9, strength=0.35, subdiv=2), B.mat("glass", band))], HIGH
    if line == "dye":
        yarn = _m(f"yarn{band}", lambda: cb.cloth(f"yarn{band}", DYES[band - 1], 0.6))
        objs = []
        for k in range(3):
            sk = cb.torus(f"skein{k}", 0.2, 0.06, loc=(0, (k - 1) * 0.16, 0.06 + (k == 1) * 0.05), rot=(0, 0, 0))
            sk.scale = (1.4, 0.55, 0.8)
            tw = sk.modifiers.new("twist", "SIMPLE_DEFORM")
            tw.deform_method = "TWIST"
            tw.angle = math.radians(140)
            tw.deform_axis = "X"
            objs.append(cb.assign(sk, yarn))
        return objs, HIGH
    if line == "paper":
        objs = []
        for k in range(8):
            s = cb.box(f"sheet{k}", (0.6, 0.44, 0.008), loc=(0.004 * k, 0.003 * k, 0.005 + k * 0.009), rot=(0, 0, 0.02 * (k % 3)))
            objs.append(cb.assign(s, B.mat("paper", band)))
        objs.append(cb.assign(cb.box("tie", (0.04, 0.46, 0.09), loc=(0, 0, 0.04)), B.mat("textile", band)))
        return objs, HIGH
    if line == "ink":
        well = cb.lathe("well", [(0, 0), (0.16, 0), (0.2, 0.05), (0.18, 0.18), (0.08, 0.22), (0.07, 0.27), (0, 0.27)])
        ink = _m(f"ink{band}", lambda: cb.solid(f"ink{band}", INKS[band - 1], 0.05, coat=1.0))
        quill = K.tube("quill", [(0.04, 0, 0.2), (0.15, 0.05, 0.45), (0.26, 0.1, 0.65)], 0.01)
        return [cb.assign(well, B.mat("glass", band)), cb.assign(cb.cylinder("ink", 0.15, 0.12, loc=(0, 0, 0.08)), ink),
                cb.assign(quill, B.named("quill", lambda: cb.solid("quill", (0.92, 0.9, 0.85), 0.5)))], UP
    if line == "oil":
        flask = cb.lathe("flask", [(0, 0), (0.18, 0), (0.22, 0.12), (0.18, 0.25), (0.06, 0.34), (0.05, 0.45), (0.065, 0.47), (0, 0.47)])
        oil = _m(f"oil{band}", lambda: cb.solid(f"oil{band}", OILS[band - 1], 0.05, transmission=0.8))
        return [cb.assign(flask, B.mat("glass", 2)), cb.assign(cb.sphere("oil", 0.17, loc=(0, 0, 0.14), scale=(1, 1, 0.75)), oil),
                cb.assign(cb.cylinder("cork", 0.05, 0.06, loc=(0, 0, 0.48)), B.mat("wood", 1))], UP
    if line == "leather":
        roll = cb.cylinder("roll", 0.14, 0.6, loc=(0, 0, 0.14), rot=(0, math.radians(90), 0))
        flap = cb.box("flap", (0.6, 0.3, 0.012), loc=(0, -0.2, 0.006))
        objs = [cb.assign(roll, B.mat("leather", band)), cb.assign(flap, B.mat("leather", band))]
        for x in (-0.18, 0.18):
            objs.append(cb.assign(cb.torus("tie", 0.145, 0.01, loc=(x, 0, 0.14), rot=(0, math.radians(90), 0)), B.named("twine", lambda: cb.solid("twine", (0.55, 0.42, 0.25), 0.85))))
        return objs, HIGH
    if line == "plank":
        objs = []
        for k in range(4):
            p = cb.box(f"plank{k}", (0.8, 0.16, 0.05), loc=(0, (k % 2) * 0.17 - 0.08, 0.025 + (k // 2) * 0.05), rot=(0, 0, 0.03 * k))
            objs.append(cb.assign(cb.bevel(p, 0.006), B.mat("wood", band)))
        return objs, HIGH
    if line == "charcoal":
        coal = _m("coal", lambda: cb.solid("coal", (0.03, 0.03, 0.03), 0.6, coat=0.2))
        objs = [cb.assign(cb.lathe("basket", [(0, 0), (0.28, 0), (0.34, 0.16), (0.32, 0.17), (0.26, 0.03), (0, 0.03)]), B.named("basket", lambda: cb.solid("basket", (0.5, 0.36, 0.18), 0.8)))]
        rnd = random.Random(band)
        for k in range(8):
            c = lump(f"coal{k}", 0.08, seed=k, strength=0.5, subdiv=2)
            c.location = ((rnd.random() - 0.5) * 0.36, (rnd.random() - 0.5) * 0.36, 0.1 + rnd.random() * 0.06)
            objs.append(cb.assign(c, coal))
        return objs, HIGH
    raise KeyError(line)


DYES = [(0.8, 0.55, 0.02), (0.28, 0.12, 0.04), (0.55, 0.03, 0.02), (0.02, 0.05, 0.35), (0.5, 0.01, 0.06), (0.22, 0.02, 0.28)]
INKS = [(0.02, 0.02, 0.02), (0.08, 0.05, 0.02), (0.3, 0.05, 0.03), (0.05, 0.08, 0.3), (0.6, 0.5, 0.2), (0.0, 0.0, 0.0)]
OILS = [(0.7, 0.55, 0.15), (0.8, 0.6, 0.2), (0.9, 0.4, 0.45), (0.7, 0.3, 0.1), (0.85, 0.5, 0.25), (0.9, 0.3, 0.1)]


def build_entry(e):
    key, band = e["key"], e.get("band", 4)
    if e.get("category") == "raw" and key.startswith("raw_"):
        skill, t = key[4:].rsplit("_", 1)
        return raw(skill, int(t))
    if key.startswith("loot_"):
        kind = key.split("_")[1]
        if kind == "scrap":
            objs = []
            rnd = random.Random(band)
            for k in range(6):
                s = cb.box(f"s{k}", (0.3 * rnd.random() + 0.1, 0.05, 0.08), loc=((rnd.random() - .5) * .4, (rnd.random() - .5) * .4, 0.05 + k * 0.02), rot=(rnd.random(), rnd.random(), rnd.random()))
                objs.append(cb.assign(s, B.mat("metal", band)))
            return objs, HIGH
        objs = []
        for k in range(5):
            objs.append(cb.assign(cb.box(f"t{k}", (0.6, 0.08, 0.05), loc=(0, (k - 2) * 0.07, 0.03 + (k % 2) * 0.05), rot=(0, 0, 0.3 * (k - 2))), B.mat("wood", band)))
        return objs, HIGH
    return None




# ── Components, supplies, trade goods ────────────────────────────────────
def _vase(profile, mat, name="vase"):
    return cb.assign(cb.lathe(name, profile), mat)


def component(key, band):
    wood, metal, tr = B.mat("wood", band), B.mat("metal", band), B.trim(band)
    cloth = B.mat("textile", band)
    if key == "thread":
        spool = cb.lathe("spool", [(0, 0), (0.16, 0), (0.16, 0.03), (0.06, 0.04), (0.06, 0.4), (0.16, 0.41), (0.16, 0.44), (0, 0.44)])
        return [cb.assign(spool, B.mat("wood", 2)), cb.assign(cb.cylinder("wound", 0.13, 0.34, loc=(0, 0, 0.22)), cloth)], UP
    if key == "sailcloth":
        objs = []
        for k in range(4):
            objs.append(cb.assign(cb.bevel(cb.box(f"fold{k}", (0.6, 0.4, 0.06), loc=(0, 0, 0.03 + k * 0.065)), 0.025, 3), cloth))
        return objs, HIGH
    if key == "rope":
        pts = [(math.cos(i * 0.32) * (0.28 - (i // 20) * 0.06), math.sin(i * 0.32) * (0.28 - (i // 20) * 0.06), 0.03 + (i % 20) * 0.0) for i in range(60)]
        pts = [(x, y, 0.03 + (i // 20) * 0.05) for i, (x, y, _) in enumerate(pts)]
        return [cb.assign(K.tube("rope", pts, 0.03), B.named("rope", lambda: cb.solid("rope", (0.55, 0.45, 0.3), 0.85)))], HIGH
    if key == "wheel":
        objs = [cb.assign(cb.torus("rim", 0.42, 0.04), wood), cb.assign(cb.cylinder("hub", 0.08, 0.14), wood),
                cb.assign(cb.torus("tyre", 0.43, 0.022), metal)]
        for k in range(10):
            a = k * math.tau / 10
            objs.append(cb.assign(K.tube(f"spoke{k}", [(math.cos(a) * 0.07, math.sin(a) * 0.07, 0), (math.cos(a) * 0.4, math.sin(a) * 0.4, 0)], 0.018), wood))
        K.group(objs, rot=(math.radians(75), 0, math.radians(-20)), loc=(0, 0, 0.45))
        return objs, UP
    if key == "fittings":
        objs = []
        for k in range(3):
            br = K.outline(f"br{k}", [(0, 0), (0.3, 0), (0.3, 0.05), (0.05, 0.05), (0.05, 0.3), (0, 0.3)], 0.06, 0.006)
            br.rotation_euler = (math.radians(90), 0, k * 0.9)
            br.location = ((k - 1) * 0.18, 0, 0.03)
            objs.append(cb.assign(br, metal))
        for k in range(6):
            objs.append(cb.assign(cb.cylinder(f"nail{k}", 0.008, 0.16, loc=(0.25 + k * 0.03, -0.25, 0.01), rot=(0, math.radians(90), k * 0.3)), tr))
        return objs, HIGH
    if key == "pulley":
        block = cb.bevel(cb.box("block", (0.22, 0.14, 0.36), loc=(0, 0, 0.4)), 0.04)
        objs = [cb.assign(block, wood), cb.assign(cb.cylinder("sheave", 0.1, 0.05, loc=(0, -0.08, 0.42), rot=(math.radians(90), 0, 0)), metal)]
        objs.append(cb.assign(K.tube("hook", K.arc(0, 0.12, 0.08, math.pi * 0.0, math.pi * 1.4, 12), 0.016), metal))
        objs.append(cb.assign(K.tube("eye", [(0, 0, 0.58), (0, 0, 0.7)], 0.015), metal))
        objs.append(cb.assign(K.tube("line", [(0.1, -0.08, 0.52), (0.12, -0.08, 0.0)], 0.014), B.named("rope", lambda: cb.solid("rope", (0.55, 0.45, 0.3), 0.85))))
        return objs, UP
    if key in ("stone", "paving"):
        stone = B.mat("stone", band)
        if key == "stone":
            objs = [cb.assign(cb.bevel(cb.box("ashlar", (0.6, 0.36, 0.3), loc=(0, 0, 0.15)), 0.03), stone),
                    cb.assign(cb.bevel(cb.box("ashlar2", (0.36, 0.3, 0.24), loc=(0.15, 0.36, 0.12), rot=(0, 0, 0.3)), 0.03), stone)]
            return objs, HIGH
        return [cb.assign(cb.bevel(cb.box(f"slab{k}", (0.42, 0.42, 0.06), loc=((k % 2) * 0.44 - 0.22, (k // 2) * 0.44 - 0.22, 0.03 + k * 0.004)), 0.015), stone) for k in range(4)], HIGH
    if key == "pipe":
        p = cb.lathe("pipe", [(0.1, 0), (0.14, 0), (0.14, 0.5), (0.18, 0.52), (0.18, 0.62), (0.13, 0.62), (0.13, 0.52), (0.1, 0.5)])
        p.rotation_euler = (0, math.radians(90), 0.4)
        p.location = (0.3, 0, 0.18)
        return [cb.assign(p, B.mat("ceramic", band))], HIGH
    if key == "chart":
        paper = B.mat("paper", band)
        sheet = cb.box("sheet", (0.7, 0.5, 0.006), loc=(0.05, 0, 0.003))
        roll = cb.cylinder("roll", 0.05, 0.54, loc=(-0.32, 0, 0.05), rot=(math.radians(90), 0, 0))
        ink = B.named("chartink", lambda: cb.solid("chartink", (0.25, 0.12, 0.05), 0.6))
        objs = [cb.assign(sheet, paper), cb.assign(roll, paper)]
        pts = [(-0.2 + i * 0.05, math.sin(i * 0.7) * 0.12, 0.008) for i in range(11)]
        objs.append(cb.assign(K.tube("route", pts, 0.006), ink))
        for k in range(4):
            objs.append(cb.assign(cb.cylinder(f"town{k}", 0.02, 0.004, loc=(pts[k * 3][0], pts[k * 3][1], 0.008)), B.named("chartred", lambda: cb.enamel("chartred", (0.5, 0.05, 0.03)))))
        return objs, HIGH
    return None


def supply(key, band):
    wood, metal = B.mat("wood", band), B.mat("metal", band)
    if key in ("arrows", "bolts"):
        quiver = cb.lathe("quiver", [(0, 0), (0.1, 0), (0.12, 0.5), (0.13, 0.55), (0, 0.55)])
        objs = [cb.assign(quiver, B.mat("leather", band))]
        n = 7 if key == "arrows" else 5
        for k in range(n):
            a = k * math.tau / n
            x, y = math.cos(a) * 0.05, math.sin(a) * 0.05
            L = 0.85 if key == "arrows" else 0.62
            objs.append(cb.assign(cb.cylinder(f"shaft{k}", 0.008, L, loc=(x, y, L / 2 + 0.05), rot=(0.05 * math.sin(a), 0.05 * math.cos(a), 0)), wood))
            fl = K.outline(f"fl{k}", [(0, 0), (0.03, 0.02), (0.03, 0.12), (0, 0.1)], 0.003, 0)
            fl.location = (x, y, L - 0.04)
            fl.rotation_euler = (0, 0, a)
            objs.append(cb.assign(fl, B.named("fletch", lambda: cb.solid("fletch", (0.85, 0.82, 0.75), 0.6))))
        return objs, UP
    if key == "provisions":
        jar = _vase([(0, 0), (0.15, 0), (0.22, 0.12), (0.2, 0.32), (0.11, 0.42), (0.12, 0.46), (0, 0.46)], B.mat("ceramic", band))
        cap = cb.sphere("seal", 0.13, loc=(0, 0, 0.46), scale=(1, 1, 0.35))
        return [jar, cb.assign(cap, B.mat("textile", band)), cb.assign(cb.torus("cord", 0.11, 0.01, loc=(0, 0, 0.43)), B.named("twine", lambda: cb.solid("twine", (0.55, 0.42, 0.25), 0.85)))], UP
    if key == "bandages":
        linen = B.named("bandage", lambda: cb.cloth("bandage", (0.86, 0.82, 0.72), 0.4))
        objs = [cb.assign(cb.cylinder("roll", 0.12, 0.14, loc=(0, 0, 0.07)), linen), cb.assign(cb.cylinder("roll2", 0.1, 0.12, loc=(0.22, 0.05, 0.06)), linen)]
        leaf = K.outline("leaf", [(0, 0), (0.08, 0.04), (0.18, 0), (0.08, -0.04)], 0.005, 0.0)
        leaf.rotation_euler = (math.radians(90), 0, 0.5)
        leaf.location = (-0.05, -0.15, 0.01)
        objs.append(cb.assign(leaf, B.named("herbleaf", lambda: cb.solid("herbleaf", (0.1, 0.3, 0.06), 0.5))))
        return objs, HIGH
    if key == "poultice":
        pot = _vase([(0, 0), (0.18, 0), (0.22, 0.12), (0.2, 0.18), (0, 0.18)], B.mat("ceramic", band))
        return [pot, cb.assign(cb.cylinder("salve", 0.18, 0.02, loc=(0, 0, 0.17)), B.named("salve", lambda: cb.solid("salve", (0.3, 0.38, 0.12), 0.4))),
                cb.assign(cb.cylinder("lid", 0.2, 0.03, loc=(0.25, 0.1, 0.015)), B.mat("ceramic", band))], HIGH
    if key == "tincture":
        vial = _vase([(0, 0), (0.08, 0), (0.09, 0.2), (0.04, 0.26), (0.035, 0.33), (0, 0.33)], B.mat("glass", band))
        liquid = cb.assign(cb.cylinder("liq", 0.075, 0.16, loc=(0, 0, 0.09)), B.named(f"tinct{band}", lambda: cb.solid(f"tinct{band}", (0.35, 0.12, 0.02), 0.05, transmission=0.7)))
        return [vial, liquid, cb.assign(cb.cylinder("stopper", 0.03, 0.05, loc=(0, 0, 0.35)), B.mat("wood", 1))], UP
    if key == "timber_patches":
        objs = [cb.assign(cb.bevel(cb.box(f"p{k}", (0.4, 0.14, 0.04), loc=(0, (k - 1) * 0.15, 0.02 + (k % 2) * 0.04), rot=(0, 0, 0.1 * k)), 0.006), wood) for k in range(3)]
        objs += [cb.assign(cb.cylinder(f"n{k}", 0.008, 0.12, loc=(0.3, -0.1 + k * 0.04, 0.008), rot=(0, math.radians(90), 0)), metal) for k in range(4)]
        objs.append(cb.assign(cb.lathe("tar", [(0, 0), (0.1, 0), (0.11, 0.12), (0, 0.12)]), B.named("tar", lambda: cb.solid("tar", (0.02, 0.015, 0.01), 0.2, coat=0.6))))
        objs[-1].location = (-0.3, 0.2, 0)
        return objs, HIGH
    if key == "water_skins":
        skin = cb.sphere("skin", 0.22, loc=(0, 0, 0.2), scale=(1, 0.7, 1.1))
        return [cb.assign(skin, B.mat("leather", band)), cb.assign(cb.cylinder("neck", 0.04, 0.12, loc=(0, 0, 0.45)), B.mat("leather", band)),
                cb.assign(K.tube("strap", K.arc(0, 0.25, 0.25, 0, math.pi, 16, y=0.0), 0.012), B.mat("leather", band))], UP
    return None


def trade(key, band):
    cloth = B.mat("textile", band)
    cer = B.mat("ceramic", band)
    if key in ("silk_bolt", "brocade"):
        objs = [cb.assign(cb.cylinder("bolt", 0.16, 0.7, loc=(0, 0, 0.16), rot=(0, math.radians(90), 0)), cloth)]
        tail = cb.box("tail", (0.5, 0.36, 0.01), loc=(0.05, -0.28, 0.005))
        objs.append(cb.assign(tail, cloth))
        if key == "brocade":
            for x in (-0.25, 0, 0.25):
                objs.append(cb.assign(cb.torus("gold", 0.162, 0.008, loc=(x, 0, 0.16), rot=(0, math.radians(90), 0)), B.trim(6)))
        return objs, HIGH
    if key == "carpet":
        dye = B.named(f"carpet{band}", lambda: cb.cloth(f"carpet{band}", DYES[band - 1], 0.3))
        objs = [cb.assign(cb.cylinder("roll", 0.13, 0.8, loc=(0, 0.1, 0.13), rot=(0, math.radians(90), 0)), dye)]
        flat = cb.box("flat", (0.8, 0.5, 0.02), loc=(0, -0.24, 0.01))
        objs.append(cb.assign(flat, dye))
        objs.append(cb.assign(cb.box("border", (0.7, 0.4, 0.022), loc=(0, -0.24, 0.012)), B.named("cream", lambda: cb.cloth("cream", (0.8, 0.72, 0.55), 0.3))))
        objs.append(cb.assign(cb.box("field", (0.58, 0.3, 0.024), loc=(0, -0.24, 0.013)), dye))
        return objs, HIGH
    if key == "storage_jar":
        return [_vase([(0, 0), (0.12, 0), (0.25, 0.2), (0.26, 0.42), (0.14, 0.62), (0.1, 0.66), (0.12, 0.7), (0, 0.7)], cer)], UP
    if key == "vase":
        return [_vase([(0, 0), (0.12, 0), (0.1, 0.04), (0.2, 0.22), (0.18, 0.38), (0.07, 0.5), (0.06, 0.6), (0.11, 0.7), (0, 0.7)], cer)], UP
    if key == "tile_panel":
        objs = []
        for k in range(9):
            t = cb.bevel(cb.box(f"tile{k}", (0.2, 0.2, 0.03), loc=((k % 3 - 1) * 0.21, (k // 3 - 1) * 0.21, 0.015)), 0.01)
            objs.append(cb.assign(t, cer if (k % 2 == 0) else B.mat("ceramic", min(6, band + 1))))
        K.group(objs, rot=(math.radians(-55), 0, math.radians(15)), loc=(0, 0, 0.3))
        return objs, UP
    if key == "mosaic_panel":
        frame = cb.bevel(cb.box("frame", (0.7, 0.7, 0.05), loc=(0, 0, 0.025)), 0.01)
        objs = [cb.assign(frame, B.mat("wood", 3))]
        gems = [(0.62, 0.05, 0.08), (0.1, 0.2, 0.7), (0.05, 0.55, 0.3), (0.85, 0.6, 0.15)]
        for k in range(25):
            x, y = (k % 5 - 2) * 0.12, (k // 5 - 2) * 0.12
            tile = cb.bevel(cb.box(f"t{k}", (0.1, 0.1, 0.03), loc=(x, y, 0.06)), 0.008)
            objs.append(cb.assign(tile, cer))
            if (k + band) % 3 == 0:
                c = gems[(k + band) % 4]
                objs.append(cb.assign(cb.sphere(f"g{k}", 0.03, loc=(x, y, 0.08), scale=(1, 1, .5)),
                                      B.named(f"mgem{c}", lambda c=c: cb.solid(f"mgem{c}", c, 0.05, transmission=0.6, ior=1.7))))
        K.group(objs, rot=(math.radians(55), 0, math.radians(-18)), loc=(0, 0, 0.32))
        return objs, UP
    if key == "inlaid_casket":
        wood = B.mat("wood", band)
        box = cb.bevel(cb.box("box", (0.56, 0.38, 0.24), loc=(0, 0, 0.12)), 0.012)
        lid = cb.bevel(cb.box("lid", (0.58, 0.4, 0.07), loc=(0, 0, 0.275)), 0.02)
        nacre = B.named("nacre", lambda: cb.solid("nacre", (0.85, 0.82, 0.85), 0.1, metallic=0.4, coat=0.8))
        objs = [cb.assign(box, wood), cb.assign(lid, wood)]
        for k in range(7):
            objs.append(cb.assign(cb.sphere(f"p{k}", 0.022, loc=(-0.21 + k * 0.07, -0.2, 0.15), scale=(1, .4, 1)), nacre))
            objs.append(cb.assign(cb.sphere(f"q{k}", 0.02, loc=(-0.21 + k * 0.07, 0.0, 0.315), scale=(1, 1, .4)), nacre))
        for x in (-0.28, 0.28):
            for y in (-0.19, 0.19):
                objs.append(cb.assign(cb.box("corner", (0.05, 0.05, 0.3), loc=(x, y, 0.15)), B.trim(band)))
        return objs, HIGH
    if key == "ledger":
        book = cb.bevel(cb.box("book", (0.46, 0.34, 0.1), loc=(0, 0, 0.05)), 0.012)
        pages = cb.box("pages", (0.44, 0.31, 0.08), loc=(0.012, 0, 0.05))
        return [cb.assign(book, B.mat("leather", band)), cb.assign(pages, B.mat("paper", band)),
                cb.assign(cb.box("clasp", (0.06, 0.05, 0.11), loc=(0.23, 0, 0.05)), B.trim(band))], HIGH
    if key == "ewer":
        body = _vase([(0, 0), (0.1, 0), (0.18, 0.16), (0.14, 0.3), (0.06, 0.42), (0.07, 0.5), (0, 0.5)], B.mat("glass", band))
        handle = K.tube("handle", K.arc(-0.14, 0.32, 0.1, -math.pi / 2, math.pi / 2, 12), 0.015)
        handle.rotation_euler = (0, 0, math.pi)
        spout = K.tube("spout", [(0.12, 0, 0.26), (0.26, 0, 0.42)], 0.02)
        return [body, cb.assign(handle, B.mat("glass", band)), cb.assign(spout, B.mat("glass", band))], UP
    return None


# ── Instruments, emblems, standards, banners, harness, bags, hulls ───────
def instrument(key, band):
    import pieces
    metal, tr = B.mat("metal", band), B.trim(band)
    if key == "compass":
        return pieces.compass(tr, B.named("bone", lambda: cb.solid("bone", (0.9, 0.84, 0.7), 0.35, sss=0.25)),
                              [cb.enamel("needle_r", (0.55, 0.03, 0.02)), metal], B.mat("glass", 2)), HIGH
    if key == "astrolabe":
        objs = [cb.assign(cb.cylinder("mater", 0.36, 0.03, loc=(0, 0, 0)), tr), cb.assign(cb.torus("limb", 0.36, 0.025), tr)]
        objs.append(cb.assign(cb.cylinder("plate", 0.32, 0.01, loc=(0, 0, 0.02)), metal))
        for k in range(8):
            a = k * math.tau / 8
            objs.append(cb.assign(K.tube(f"rete{k}", [(0, 0, 0.03), (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.03)], 0.006), tr))
        objs.append(cb.assign(cb.torus("rete_ring", 0.2, 0.008, loc=(0.06, 0, 0.03)), tr))
        objs.append(cb.assign(cb.torus("throne", 0.06, 0.015, loc=(0, 0.42, 0), rot=(math.radians(90), 0, 0)), tr))
        K.group(objs, rot=(math.radians(70), 0, math.radians(-15)), loc=(0, 0, 0.45))
        return objs, UP
    if key == "water_clock":
        bowl = cb.lathe("bowl", [(0, 0), (0.3, 0), (0.36, 0.2), (0.34, 0.21), (0.28, 0.03), (0, 0.03)])
        water = cb.cylinder("water", 0.31, 0.01, loc=(0, 0, 0.15))
        cup = cb.lathe("cup", [(0, 0.12), (0.1, 0.12), (0.16, 0.22), (0.15, 0.23), (0.09, 0.13), (0, 0.13)])
        return [cb.assign(bowl, tr), cb.assign(water, B.mat("glass", 2)), cb.assign(cup, metal)], HIGH
    if key == "spyglass":
        objs = []
        for k, (r, L) in enumerate(((0.07, 0.4), (0.06, 0.35), (0.05, 0.3))):
            x = k * 0.3
            objs.append(cb.assign(cb.cylinder(f"tube{k}", r, L, loc=(x, 0, 0.08), rot=(0, math.radians(90), 0)), tr if k == 0 else B.mat("leather", band)))
            objs.append(cb.assign(cb.torus(f"ring{k}", r, 0.008, loc=(x + L / 2, 0, 0.08), rot=(0, math.radians(90), 0)), tr))
        objs.append(cb.assign(cb.cylinder("lens", 0.065, 0.01, loc=(-0.2, 0, 0.08), rot=(0, math.radians(90), 0)), B.mat("glass", 5)))
        K.group(objs, rot=(0, 0, math.radians(25)))
        return objs, HIGH
    if key == "quadrant":
        q = K.outline("quad", [(0, 0)] + [(math.cos(a) * 0.5, math.sin(a) * 0.5) for a in [i * math.pi / 2 / 16 for i in range(17)]], 0.02, 0.004)
        objs = [cb.assign(q, metal)]
        objs.append(cb.assign(K.tube("plumb", [(0.0, -0.012, 0.5), (0.22, -0.012, 0.18)], 0.003), B.named("rope", lambda: cb.solid("rope", (0.55, 0.45, 0.3), 0.85))))
        objs.append(cb.assign(cb.sphere("bob", 0.025, loc=(0.22, -0.012, 0.17)), tr))
        K.group(objs, rot=(0, 0, math.radians(-20)), loc=(-0.2, 0, 0.02))
        return objs, UP
    if key == "kamal":
        board = cb.bevel(cb.box("board", (0.3, 0.02, 0.2), loc=(0, 0, 0.3)), 0.006)
        knots = [cb.assign(cb.sphere(f"k{k}", 0.012, loc=(0, -0.1 - k * 0.08, 0.3)), B.named("rope", lambda: cb.solid("rope", (0.55, 0.45, 0.3), 0.85))) for k in range(5)]
        return [cb.assign(board, B.mat("wood", band)), cb.assign(K.tube("cord", [(0, 0, 0.3), (0, -0.5, 0.25)], 0.004), B.named("rope", lambda: cb.solid("rope", (0.55, 0.45, 0.3), 0.85)))] + knots, UP
    return None


def emblem(key, band):
    tr, metal = B.trim(band), B.mat("metal", band)
    import arms
    if key == "guild_seal":
        handle = cb.lathe("handle", [(0, 0.06), (0.12, 0.06), (0.08, 0.12), (0.05, 0.3), (0.07, 0.36), (0.04, 0.4), (0, 0.4)])
        face = cb.cylinder("face", 0.14, 0.06, loc=(0, 0, 0.03))
        return [cb.assign(handle, B.mat("wood", band)), cb.assign(face, tr)], UP
    if key == "guild_badge":
        objs = [cb.assign(cb.cylinder("disc", 0.25, 0.03, loc=(0, 0, 0.015)), arms.lacquer(band)), cb.assign(cb.torus("frame", 0.25, 0.02, loc=(0, 0, 0.02)), tr)]
        for k in range(8):
            a = k * math.tau / 8
            objs.append(cb.assign(K.tube(f"ray{k}", [(0, 0, 0.035), (math.cos(a) * 0.18, math.sin(a) * 0.18, 0.035)], 0.01), tr))
        objs.append(cb.assign(cb.sphere("boss", 0.05, loc=(0, 0, 0.04), scale=(1, 1, 0.5)), tr))
        return objs, HIGH
    ring = cb.torus("ring", 0.12, 0.03, loc=(0, 0, 0.15), rot=(math.radians(90), 0, 0))
    bezel = cb.cylinder("bezel", 0.07, 0.05, loc=(0, 0, 0.28))
    return [cb.assign(ring, tr), cb.assign(bezel, tr), cb.assign(cb.cylinder("stone", 0.055, 0.02, loc=(0, 0, 0.31)), arms.lacquer(band))], UP


def flag(key, band):
    import arms
    cloth = B.mat("textile", band)
    tr, wood = B.trim(band), B.mat("wood", band)
    pole_h = 1.2
    objs = [cb.assign(cb.cylinder("pole", 0.02, pole_h, loc=(0, 0, pole_h / 2)), wood),
            cb.assign(cb.lathe("foot", [(0, 0), (0.2, 0), (0.2, 0.04), (0.05, 0.07), (0, 0.07)]), wood)]
    top = pole_h
    if key in ("formation_standard", "command_standard", "guild_banner"):
        objs.append(cb.assign(cb.cylinder("bar", 0.015, 0.56, loc=(0, 0, top - 0.06), rot=(0, math.radians(90), 0)), wood))
        h = 0.55 if key != "formation_standard" else 0.4
        cl = cb.box("cloth", (0.52, 0.01, h), loc=(0, -0.02, top - 0.06 - h / 2))
        w = cl.modifiers.new("sub", "SUBSURF")
        w.levels = 3
        wav = cl.modifiers.new("wave", "WAVE")
        wav.use_x, wav.use_y = True, False
        wav.height = 0.02
        wav.width = 0.25
        objs.append(cb.assign(cl, cloth))
        objs.append(cb.assign(cb.box("field", (0.3, 0.012, h * 0.5), loc=(0, -0.03, top - 0.06 - h / 2)), arms.lacquer(band)))
        if key == "guild_banner":
            for k in range(9):
                objs.append(cb.assign(K.tube(f"fringe{k}", [(-0.24 + k * 0.06, -0.02, top - 0.06 - h), (-0.24 + k * 0.06, -0.02, top - 0.12 - h)], 0.006), tr))
    else:
        pts = [(0.02, 0), (0.6, -0.06), (0.02, -0.25)] if key == "signal_pennant" else [(0.02, 0), (0.7, -0.03), (0.55, -0.12), (0.7, -0.22), (0.02, -0.2)]
        if key == "fleet_ensign":
            pts = [(0.02, 0), (0.9, -0.04), (0.9, -0.12), (0.02, -0.16)]
        f = K.outline("flag", [(x, top + z) for x, z in pts], 0.008, 0.0)
        objs.append(cb.assign(f, cloth))
    objs.append(cb.assign(cb.lathe("finial", [(0, top + 0.18), (0.03, top + 0.08), (0.04, top), (0, top)]), tr))
    return objs, UP


def tackle(key, band):
    leather, tr = B.mat("leather", band), B.trim(band)
    if key in ("war_saddle", "camel_saddle", "riding_harness"):
        if key == "riding_harness":
            objs = [cb.assign(cb.torus(f"strap{k}", 0.16 + k * 0.05, 0.012, loc=(k * 0.05, 0, 0.02 + k * 0.02)), leather) for k in range(3)]
            objs += [cb.assign(cb.torus(f"bit{k}", 0.05, 0.01, loc=(0.3, (k - 0.5) * 0.2, 0.05), rot=(math.radians(90), 0, 0)), tr) for k in range(2)]
            return objs, HIGH
        objs = tack((0.3, 0.12, 0.05) if key == "war_saddle" else (0.6, 0.4, 0.2), band)
        if key == "camel_saddle":
            for x in (-0.2, 0.2):
                objs.append(cb.assign(K.tube("arch", K.arc(x, 0.5, 0.12, 0, math.pi, 10), 0.018), B.mat("wood", band)))
        return objs, UP
    # rigging: furled sail on a yard plus coiled line
    yard = cb.cylinder("yard", 0.025, 1.2, loc=(0, 0, 0.3), rot=(0, math.radians(90), 0.3))
    sail = cb.cylinder("furl", 0.07, 1.0, loc=(0, 0, 0.23), rot=(0, math.radians(90), 0.3))
    objs = [cb.assign(yard, B.mat("wood", band)), cb.assign(sail, B.mat("textile", band))]
    pts = [(0.3 + math.cos(i * 0.4) * 0.15, -0.3 + math.sin(i * 0.4) * 0.15, 0.03 + i * 0.002) for i in range(40)]
    objs.append(cb.assign(K.tube("coil", pts, 0.018), B.named("rope", lambda: cb.solid("rope", (0.55, 0.45, 0.3), 0.85))))
    if key == "square_rigging":
        objs.append(cb.assign(cb.cylinder("yard2", 0.02, 1.0, loc=(0.1, 0.25, 0.1), rot=(0, math.radians(90), 0.3)), B.mat("wood", band)))
    return objs, HIGH


def bag(key, band):
    if key == "cargo_fittings":
        wood = B.mat("wood", band)
        barrel = cb.lathe("barrel", [(0, 0), (0.17, 0), (0.21, 0.2), (0.17, 0.4), (0, 0.4)])
        objs = [cb.assign(barrel, wood), cb.assign(cb.torus("hoop", 0.2, 0.012, loc=(0, 0, 0.1)), B.mat("metal", band)),
                cb.assign(cb.torus("hoop2", 0.2, 0.012, loc=(0, 0, 0.3)), B.mat("metal", band))]
        objs.append(cb.assign(cb.bevel(cb.box("crate", (0.36, 0.36, 0.3), loc=(0.4, 0.1, 0.15)), 0.01), wood))
        return objs, UP
    mat = B.mat("textile", band) if key == "khurjin" else (B.named("basket", lambda: cb.solid("basket", (0.5, 0.36, 0.18), 0.8)) if key == "panniers" else B.mat("leather", band))
    objs = []
    for side in (-1, 1):
        b = cb.bevel(cb.box(f"bag{side}", (0.3, 0.16, 0.36), loc=(side * 0.22, 0, 0.18)), 0.06, 4)
        objs.append(cb.assign(b, mat))
        objs.append(cb.assign(cb.bevel(cb.box(f"flap{side}", (0.31, 0.17, 0.12), loc=(side * 0.22, -0.005, 0.34)), 0.03), B.mat("leather", band)))
        objs.append(cb.assign(cb.sphere(f"buckle{side}", 0.025, loc=(side * 0.22, -0.09, 0.3)), B.trim(band)))
    objs.append(cb.assign(cb.box("yoke", (0.2, 0.16, 0.03), loc=(0, 0, 0.36)), B.mat("leather", band)))
    return objs, UP


def hull(band, length=1.0, beam=0.3, depth=0.18, sheer=0.08, mast=True, galley=False):
    """Lofted dhow-style hull on a cradle."""
    wood = B.mat("wood", band)
    mesh = bpy.data.meshes.new("hull")
    bm = bmesh.new()
    rows = []
    n, m = 16, 8
    for i in range(n + 1):
        u = i / n
        x = (u - 0.5) * length
        width = beam * math.sin(math.pi * (0.04 + 0.92 * u)) ** 0.7
        top = depth + sheer * ((2 * u - 1) ** 2)
        row = []
        for j in range(m + 1):
            v = j / m * math.pi
            row.append(bm.verts.new((x, -math.cos(v) * width, top - math.sin(v) * depth * (0.3 + 0.7 * math.sin(math.pi * u) ** 0.5))))
        rows.append(row)
    for i in range(n):
        for j in range(m):
            bm.faces.new((rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]))
    bm.to_mesh(mesh)
    bm.free()
    h = bpy.data.objects.new("hull", mesh)
    bpy.context.collection.objects.link(h)
    h.modifiers.new("t", "SOLIDIFY").thickness = 0.015
    h.modifiers.new("s", "SUBSURF").levels = 2
    for p in mesh.polygons:
        p.use_smooth = True
    h.location.z = 0.2
    objs = [cb.assign(h, wood)]
    for x in (-0.25, 0.25):
        objs.append(cb.assign(cb.bevel(cb.box("cradle", (0.06, beam * 1.6, 0.2), loc=(x * length, 0, 0.1)), 0.01), B.mat("wood", 3)))
    if mast:
        objs.append(cb.assign(cb.cylinder("mast", 0.015, 0.9, loc=(0.05, 0, 0.7)), wood))
        yard = cb.cylinder("yard", 0.01, 0.9, loc=(0.05, 0, 0.95), rot=(0, math.radians(65), 0))
        objs.append(cb.assign(yard, wood))
    if galley:
        for k in range(6):
            objs.append(cb.assign(cb.cylinder(f"oar{k}", 0.008, 0.5, loc=(-0.25 + k * 0.1, -beam - 0.1, 0.32), rot=(math.radians(70), 0, 0)), wood))
    return objs, UP


HULLS = {"sambuq_hull": dict(length=1.0, beam=0.26), "jalibut_hull": dict(length=0.9, beam=0.3, sheer=0.04),
         "battil_hull": dict(length=1.1, beam=0.22, sheer=0.12), "ghanjah_hull": dict(length=1.1, beam=0.32, depth=0.22),
         "baghlah_hull": dict(length=1.2, beam=0.36, depth=0.24), "galley_hull": dict(length=1.3, beam=0.24, mast=False, galley=True)}


def build(family, band):
    if family in ("bar", "glass", "dye", "paper", "ink", "oil", "leather", "plank", "charcoal"):
        return refined(family, band)
    for fn in (component, supply, trade, instrument):
        r = fn(family, band)
        if r is not None:
            return r
    if family in ("guild_seal", "guild_badge", "signet"):
        return emblem(family, band)
    if family in ("formation_standard", "signal_pennant", "command_standard", "guild_banner", "caravan_banner", "fleet_ensign"):
        return flag(family, band)
    if family in ("riding_harness", "war_saddle", "camel_saddle", "lateen_rigging", "square_rigging", "fore_aft_rigging"):
        return tackle(family, band)
    if family in ("saddlebags", "panniers", "khurjin", "cargo_fittings"):
        return bag(family, band)
    if family in HULLS:
        return hull(band, **HULLS[family])
    return None
