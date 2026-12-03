"""Bake the game's UI skin: backgrounds, panels, buttons, wells, bars, tabs, nav.

blender -b -P art/blender/ui_kit.py -- [name,name,...]
Output: art/out/ui/<name>.png (+ art/out/ui/ui_kit.json with 9-slice insets).
1 Blender unit = 100 px. Flat elements are shot top-down with an ortho camera.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402

import bands as B  # noqa: E402
import cabinet as cb  # noqa: E402
import goods  # noqa: E402
import kit as K  # noqa: E402
import pieces  # noqa: E402

OUT = os.path.join(cb.OUT, "ui")
SLICES = {}


def stage(w, h, samples=64, catcher=True, light=1.0):
    cb.reset_scene(max(w, h), samples)
    B.reset()
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.16 * light
    for name, loc, energy, color, size in (("key", (-9, 7, 5), 3400, (1.0, 0.82, 0.6), 5),
                                           ("fill", (7, -5, 8), 260, (0.8, 0.88, 1.0), 10)):
        L = bpy.data.lights.new(name, "AREA")
        L.energy, L.color, L.size = energy * light, color, size
        o = bpy.data.objects.new(name, L)
        sc.collection.objects.link(o)
        o.location = loc
        o.rotation_euler = (-o.location).to_track_quat("-Z", "Y").to_euler() if False else (0, 0, 0)
        direction = bpy.data.objects[name].location * -1
        o.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    if catcher:
        bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.01))
        bpy.context.active_object.is_shadow_catcher = True
    cam_d = bpy.data.cameras.new("cam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = max(w, h) / 100
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    cam.location = (0, 0, 20)
    sc.camera = cam
    return sc


def grain(name, dark=(0.05, 0.025, 0.012), light=(0.19, 0.095, 0.042), scale=22.0, coat=0.35):
    """Straight plank grain running along X (for beams, bars, desks, frames)."""
    mat, nt, bsdf = cb._principled(name)
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (0.08, 1.0, 1.0)
    wave = nt.nodes.new("ShaderNodeTexWave")
    wave.wave_type = "BANDS"
    wave.bands_direction = "Y"
    wave.inputs["Scale"].default_value = scale
    wave.inputs["Distortion"].default_value = 2.5
    wave.inputs["Detail"].default_value = 8
    wave.inputs["Detail Roughness"].default_value = 0.7
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 40
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*dark, 1)
    ramp.color_ramp.elements[1].color = (*light, 1)
    mixv = nt.nodes.new("ShaderNodeMath")
    mixv.operation = "MULTIPLY_ADD"
    mixv.inputs[1].default_value = 0.25
    nt.links.new(coord.outputs["Object"], mapping.inputs["Vector"])
    nt.links.new(mapping.outputs["Vector"], wave.inputs["Vector"])
    nt.links.new(noise.outputs["Fac"], mixv.inputs[0])
    nt.links.new(wave.outputs["Fac"], mixv.inputs[2])
    nt.links.new(mixv.outputs[0], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.38
    bsdf.inputs["Coat Weight"].default_value = coat
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.06
    nt.links.new(wave.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def edge_darken(mat, edge_color, width=0.08, strength=1.0):
    """Darken a material towards the edges of its object's bounds (burnt parchment, worn leather)."""
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    src = bsdf.inputs["Base Color"].links[0].from_socket if bsdf.inputs["Base Color"].links else None
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(coord.outputs["Generated"], sep.inputs[0])
    def m(op, a, b=None):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = op
        if isinstance(a, float):
            n.inputs[0].default_value = a
        else:
            nt.links.new(a, n.inputs[0])
        if b is not None:
            if isinstance(b, float):
                n.inputs[1].default_value = b
            else:
                nt.links.new(b, n.inputs[1])
        return n.outputs[0]
    ex = m("MINIMUM", sep.outputs[0], m("SUBTRACT", 1.0, sep.outputs[0]))
    ey = m("MINIMUM", sep.outputs[1], m("SUBTRACT", 1.0, sep.outputs[1]))
    e = m("MINIMUM", ex, ey)
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 14
    wobble = m("MULTIPLY", noise.outputs["Fac"], width * 0.6)
    t = m("DIVIDE", m("ADD", e, wobble), width * 1.3)
    t = m("MINIMUM", t, 1.0)
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.inputs[6].default_value = (*edge_color, 1)
    if src:
        nt.links.new(src, mix.inputs[7])
    else:
        mix.inputs[7].default_value = bsdf.inputs["Base Color"].default_value
    nt.links.new(t, mix.inputs[0])
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])


def parchment_mat(name="ui_parchment", base=(0.86, 0.75, 0.54), edge=(0.42, 0.24, 0.1)):
    mat = cb.solid(name, base, 0.85, sheen=0.3)
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 6
    noise.inputs["Detail"].default_value = 12
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (base[0] * 0.86, base[1] * 0.82, base[2] * 0.76, 1)
    ramp.color_ramp.elements[1].color = (min(1, base[0] * 1.06), min(1, base[1] * 1.05), min(1, base[2] * 1.04), 1)
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    fib = nt.nodes.new("ShaderNodeTexNoise")
    fib.inputs["Scale"].default_value = 120
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.08
    nt.links.new(fib.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.inputs["Scale"].default_value = 2.2
    stain = nt.nodes.new("ShaderNodeMapRange")
    stain.inputs["From Min"].default_value = 0.0
    stain.inputs["From Max"].default_value = 0.35
    nt.links.new(vor.outputs["Distance"], stain.inputs["Value"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.inputs[6].default_value = (base[0] * 0.78, base[1] * 0.68, base[2] * 0.52, 1)
    nt.links.new(stain.outputs["Result"], mix.inputs[0])
    nt.links.new(ramp.outputs["Color"], mix.inputs[7])
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    bump.inputs["Strength"].default_value = 0.18
    edge_darken(mat, edge, 0.09)
    return mat


def leather_mat(name="ui_leather", base=(0.16, 0.07, 0.035)):
    mat = cb.leather(name, base)
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.inputs["Scale"].default_value = 90
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.45
    nt.links.new(vor.outputs["Distance"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.55
    edge_darken(mat, (0.04, 0.015, 0.008), 0.07)
    return mat


def stitches(w, h, inset, mat, z):
    objs = []
    for side in range(4):
        L = (w if side % 2 == 0 else h) - 2 * inset
        n = int(L / 0.16)
        for k in range(n):
            t = -L / 2 + (k + 0.5) * L / n
            x, y = (t, -h / 2 + inset) if side == 0 else (w / 2 - inset, t) if side == 1 else (t, h / 2 - inset) if side == 2 else (-w / 2 + inset, t)
            st = cb.box("st", (0.09 if side % 2 == 0 else 0.025, 0.025 if side % 2 == 0 else 0.09, 0.02), loc=(x, y, z))
            objs.append(cb.assign(st, mat))
    return objs


def slab(name, w, h, d, mat, bevel=0.04, loc=(0, 0, 0)):
    o = cb.box(name, (w, h, d), loc=(loc[0], loc[1], loc[2] + d / 2))
    cb.bevel(o, bevel, 4)
    return cb.assign(o, mat)


def corner(name, x, y, rot, size, mat, rivet_mat):
    # Negative z so the L points inward once laid flat (x, z) -> (x, -z).
    pts = [(0, 0), (size, 0), (size, -size * 0.26), (size * 0.26, -size * 0.26), (size * 0.26, -size), (0, -size)]
    o = K.outline(name, pts, 0.09, 0.02)
    o.rotation_euler = (math.radians(90), 0, 0)
    root = K.group([o], loc=(x, y, 0.06), rot=(0, 0, rot))
    objs = [cb.assign(o, mat)]
    for i, (px, py) in enumerate(((size * 0.13, -size * 0.7), (size * 0.7, -size * 0.13), (size * 0.13, -size * 0.13))):
        r = cb.sphere(f"{name}_r{i}", 0.05, loc=(px, -0.06, py), scale=(1, 0.5, 1))
        r.parent = o
        objs.append(cb.assign(r, rivet_mat))
    return objs


def framed_panel(w, h, surface_mat, trim, corner_size=0.7):
    objs = [slab("sheet", w, h, 0.05, surface_mat, 0.03)]
    hw, hh = w / 2, h / 2
    for i, (x, y, r) in enumerate(((-hw, -hh, 0), (hw, -hh, math.pi / 2), (hw, hh, math.pi), (-hw, hh, -math.pi / 2))):
        objs += corner(f"c{i}", x, y, r, corner_size, trim, trim)
    return objs


def render(name, slice_px=None):
    cb.render(os.path.join(OUT, f"{name}.png"))
    if slice_px is not None:
        SLICES[name] = slice_px


# ── Elements ───────────────────────────────────────────────────────────────
def panel_parchment():
    stage(600, 600)
    framed_panel(5.4, 5.4, parchment_mat(), B.trim(3))
    render("panel_parchment", 110)


def panel_leather():
    stage(600, 600)
    framed_panel(5.4, 5.4, leather_mat(), B.trim(3))
    stitches(5.4, 5.4, 0.32, cb.solid("thread_gold", (0.7, 0.52, 0.22), 0.6), 0.06)
    render("panel_leather", 110)


def panel_note():
    """Small parchment card without corners: list rows and tooltips."""
    stage(400, 200)
    slab("note", 3.7, 1.7, 0.04, parchment_mat("ui_note", (0.9, 0.81, 0.62), (0.55, 0.36, 0.17)), 0.04)
    render("panel_note", 40)


def beam_top():
    stage(1080, 240)
    wood = grain("beam_wood")
    slab("beam", 10.8, 2.2, 0.3, wood, 0.08)
    slab("groove", 10.5, 0.05, 0.02, cb.solid("groove_dark", (0.02, 0.01, 0.005), 0.6), 0.01, loc=(0, 0.75, 0.3))
    brass = B.trim(3)
    slab("inlay", 10.4, 0.06, 0.05, brass, 0.01, loc=(0, -0.9, 0.3))
    slab("inlay2", 10.4, 0.04, 0.05, brass, 0.01, loc=(0, -0.78, 0.3))
    for x in (-5.0, 5.0):
        r = cb.lathe("ros", [(0, 0.14), (0.28, 0.1), (0.32, 0.04), (0, 0.04)])
        r.location = (x, 0.1, 0.3)
        cb.assign(r, brass)
    render("beam_top")


def nav_bar():
    stage(1080, 220)
    wood = grain("nav_wood", scale=26)
    slab("bar", 10.8, 2.2, 0.25, wood, 0.06)
    slab("rail", 10.6, 0.05, 0.05, B.trim(3), 0.01, loc=(0, 1.0, 0.25))
    render("nav_bar")


def button(name, face, w=3.6, h=1.2):
    stage(int(w * 100), int(h * 100))
    slab("rim", w - 0.1, h - 0.12, 0.12, B.trim(3), 0.18)
    slab("face", w - 0.34, h - 0.36, 0.16, face(), 0.14)
    render(name, 46)


def buttons():
    button("btn_lacquer", lambda: cb.solid("lacq", (0.42, 0.05, 0.03), 0.22, coat=0.8))
    button("btn_verdigris", lambda: cb.solid("verd", (0.06, 0.26, 0.2), 0.25, coat=0.7))
    button("btn_brass", lambda: cb.metal("btnbrass", (0.86, 0.6, 0.24), 0.28))
    button("btn_dim", lambda: cb.solid("dim", (0.3, 0.25, 0.2), 0.6))


def well():
    stage(256, 256)
    wood = grain("well_wood", scale=40)
    slab("frame", 2.4, 2.4, 0.18, wood, 0.06)
    slab("rim", 2.06, 2.06, 0.2, B.trim(3), 0.04)
    slab("velvet", 1.9, 1.9, 0.21, cb.cloth("velvet", (0.1, 0.04, 0.05), 1.0), 0.03)
    render("well", 30)


def well_round():
    stage(256, 256)
    d = cb.lathe("disc", [(0, 0.0), (1.18, 0.0), (1.2, 0.12), (1.06, 0.2), (0.98, 0.16), (0, 0.16)])
    cb.assign(d, B.trim(3))
    v = cb.cylinder("velvet", 0.97, 0.02, loc=(0, 0, 0.17))
    cb.assign(v, cb.cloth("velvet_r", (0.1, 0.04, 0.05), 1.0))
    render("well_round")


def tube():
    stage(600, 70)
    slab("groove", 5.9, 0.6, 0.08, cb.wood("groove", (0.04, 0.02, 0.01), (0.1, 0.05, 0.02)), 0.05)
    slab("rim", 5.94, 0.64, 0.05, B.trim(3), 0.03)
    slab("inner", 5.7, 0.4, 0.1, cb.solid("tube_dark", (0.03, 0.02, 0.015), 0.4), 0.05)
    render("tube_track", 34)
    stage(600, 70, catcher=False)
    gold = cb.metal("tube_gold", (1.0, 0.68, 0.2), 0.16, 0.04)
    slab("fill", 5.7, 0.4, 0.14, gold, 0.12)
    render("tube_fill", 30)


def tabs():
    for name, color, brass in (("tab_active", (0.42, 0.22, 0.1), True), ("tab_idle", (0.2, 0.1, 0.05), False)):
        stage(300, 110)
        slab("tab", 2.9, 1.0, 0.08, leather_mat(f"tl_{name}", color), 0.2)
        if brass:
            slab("stitch", 2.6, 0.04, 0.03, B.trim(4), 0.01, loc=(0, -0.38, 0.08))
        render(name, 36)


def medallions():
    for name, center in (("nav_idle", (0.06, 0.04, 0.03)), ("nav_active", (0.42, 0.05, 0.03))):
        stage(220, 220)
        d = cb.lathe("m", [(0, 0), (1.02, 0), (1.05, 0.1), (0.94, 0.18), (0.86, 0.15), (0, 0.15)])
        cb.assign(d, B.trim(3))
        for k in range(24):
            a = k * math.tau / 24
            tick = cb.box(f"t{k}", (0.03, 0.08, 0.02), loc=(math.cos(a) * 0.96, math.sin(a) * 0.96, 0.17), rot=(0, 0, a))
            cb.assign(tick, B.trim(5))
        e = cb.cylinder("e", 0.84, 0.03, loc=(0, 0, 0.16))
        cb.assign(e, cb.solid(f"e_{name}", center, 0.2, coat=0.8))
        render(name)


def divider():
    stage(1000, 60, catcher=False)
    brass = B.trim(3)
    slab("l", 4.2, 0.04, 0.03, brass, 0.01, loc=(-2.6, 0, 0))
    slab("r", 4.2, 0.04, 0.03, brass, 0.01, loc=(2.6, 0, 0))
    for x in (-0.5, 0.5):
        cb.assign(cb.sphere("dot", 0.05, loc=(x, 0, 0.03)), brass)
    s = K.outline("diamond", [(-0.22, 0), (0, 0.22), (0.22, 0), (0, -0.22)], 0.05, 0.01)
    s.rotation_euler = (math.radians(90), 0, 0)
    cb.assign(s, brass)
    render("divider")


def badge():
    stage(120, 120)
    h = cb.lathe("hex", [(0, 0), (0.55, 0), (0.56, 0.06), (0.5, 0.12), (0, 0.12)], steps=6)
    cb.assign(h, B.trim(3))
    i = cb.lathe("in", [(0, 0.1), (0.44, 0.1), (0.44, 0.14), (0, 0.14)], steps=6)
    cb.assign(i, cb.solid("badge_in", (0.08, 0.05, 0.03), 0.3, coat=0.5))
    render("badge")


def backdrop(name, light=1.0, props=True):
    stage(1080, 2400, samples=96, catcher=False, light=light)
    sc = bpy.context.scene
    wood = grain("desk", scale=9)
    slab("desk", 14, 28, 0.3, wood, 0.02, loc=(0, 0, -0.32))
    chart = slab("chart", 9.4, 21, 0.02, parchment_mat("chart", (0.82, 0.7, 0.48), (0.38, 0.2, 0.08)), 0.01, loc=(0.25, -0.4, 0))
    chart.rotation_euler = (0, 0, math.radians(-3))
    ink = cb.solid("chart_ink", (0.28, 0.15, 0.06), 0.7)
    rnd = random.Random(7)
    for k in range(9):  # routes drawn on the chart
        pts = [(-4 + j * 1.0, -9 + k * 2.3 + math.sin(j * 0.8 + k) * 0.6, 0.04) for j in range(9)]
        cb.assign(K.tube(f"route{k}", pts, 0.012), ink)
    for k in range(14):  # towns
        cb.assign(cb.cylinder(f"town{k}", 0.07, 0.01, loc=(rnd.uniform(-4, 4.5), rnd.uniform(-9.5, 9.5), 0.04)), cb.enamel("town_red", (0.45, 0.05, 0.03)))
    if props:
        comp = pieces.compass(B.trim(3), cb.solid("bone", (0.9, 0.84, 0.7), 0.35, sss=0.2), [cb.enamel("nr", (0.55, 0.03, 0.02)), B.mat("metal", 4)], B.mat("glass", 2))
        K.group(comp, loc=(-4.6, 10.2, 0.02), scale=4.2)
        ink_objs, _ = goods.refined("ink", 4)
        K.group(ink_objs, loc=(4.8, -10.6, 0.0), scale=2.6)
        coins = B.trim(5)
        for k in range(7):
            cb.assign(cb.cylinder(f"coin{k}", 0.32, 0.05, loc=(4.2 + (k % 3) * 0.18, 9.2 + k * 0.02, 0.03 + k * 0.05)), coins)
        blade, _ = __import__("arms")._blade(5, **__import__("arms").BLADES["shamshir"])
        K.group(blade, loc=(-4.4, -9.6, 0.05), rot=(math.radians(90), 0, math.radians(18)), scale=4.5)
    # Lamp pool: strong warm spot from the top-left, darker edges.
    spot = bpy.data.lights.new("lamp", "SPOT")
    spot.energy = 9000 * light
    spot.spot_size = math.radians(75)
    spot.spot_blend = 1.0
    spot.color = (1.0, 0.78, 0.52)
    so = bpy.data.objects.new("lamp", spot)
    sc.collection.objects.link(so)
    so.location = (-2.5, 4, 14)
    so.rotation_euler = (math.radians(12), math.radians(-8), 0)
    sc.render.film_transparent = False
    render(name)


def drawer():
    stage(800, 2400, samples=64, catcher=False)
    slab("drawer", 8, 24, 0.2, leather_mat("drawer_l", (0.13, 0.06, 0.03)), 0.05)
    slab("edge", 0.18, 24, 0.24, grain("drawer_edge"), 0.03, loc=(3.92, 0, 0))
    bpy.context.scene.render.film_transparent = False
    render("drawer")


# Control glyphs: Material Icons outlines (Apache 2.0) used only as silhouettes,
# extruded and bevelled into brass relief with a soft cast shadow.
ICON_FONT = os.environ.get(
    "ICON_FONT", "C:/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf")
GLYPHS = {
    "back": 0xF572, "close": 0xF647, "chevron": 0xF63B, "add": 0xF537, "remove": 0xF00EB,
    "search": 0xF013D, "menu": 0xF8B6, "lock": 0xF889, "check": 0xF026E, "ring": 0xF00D8,
    "refresh": 0xF59E, "star": 0xF01D3, "share": 0xF016A, "stop": 0xF3E9, "flag": 0xF768,
    "sun": 0xF02AE, "snow": 0xF516, "leaf": 0xF6F2, "flower": 0xF86C, "block": 0xF5BE,
}


def glyph(name, code):
    stage(192, 192, samples=48, light=1.4)
    # Flat metal faces mirror what is behind the camera: give them a warm sky.
    top = bpy.data.lights.new("top", "AREA")
    top.energy, top.color, top.size = 170, (1.0, 0.8, 0.5), 8
    top_o = bpy.data.objects.new("top", top)
    bpy.context.scene.collection.objects.link(top_o)
    top_o.location = (-1.5, 1.5, 26)
    # AgX bleaches bright brass to beige; Standard keeps the gold saturated.
    bpy.context.scene.view_settings.view_transform = "Standard"
    bpy.context.scene.view_settings.look = "None"
    font = bpy.data.fonts.load(ICON_FONT, check_existing=True)
    curve = bpy.data.curves.new(f"g_{name}", "FONT")
    curve.font, curve.body, curve.size = font, chr(code), 1.5
    curve.extrude, curve.bevel_depth, curve.bevel_resolution = 0.05, 0.022, 3
    obj = bpy.data.objects.new(f"g_{name}", curve)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    lo = [min(c[i] for c in obj.bound_box) for i in range(3)]
    hi = [max(c[i] for c in obj.bound_box) for i in range(3)]
    obj.location = (-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, 0.08)
    cb.assign(obj, cb.metal("glyph_brass", (1.0, 0.76, 0.34), 0.2, wear=0.05))
    render(f"glyph_{name}")


def glyphs():
    for name, code in GLYPHS.items():
        glyph(name, code)


ALL = {
    "panel_parchment": panel_parchment, "panel_leather": panel_leather, "panel_note": panel_note, "beam_top": beam_top,
    "nav_bar": nav_bar, "buttons": buttons, "well": well, "well_round": well_round, "tube": tube, "tabs": tabs,
    "medallions": medallions, "divider": divider, "badge": badge, "drawer": drawer, "glyphs": glyphs,
    "bg_desk": lambda: backdrop("bg_desk", 1.0), "bg_desk_dark": lambda: backdrop("bg_desk_dark", 0.35),
}

wanted = cb.args()[0].split(",") if cb.args() else list(ALL)
for n in wanted:
    ALL[n]()
os.makedirs(OUT, exist_ok=True)
path = os.path.join(OUT, "ui_kit.json")
old = json.load(open(path)) if os.path.exists(path) else {}
old.update(SLICES)
json.dump(old, open(path, "w"), indent=1)
print("UI KIT", wanted)
