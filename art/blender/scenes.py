"""Animated activity dioramas, baked as seamless loops.

blender -b -P art/blender/scenes.py -- forge,voyage [--frames 32] [--samples 24]
Frames -> art/out/scenes/<id>/####.png ; art/scenes_pack.py turns them into animated WebP.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402

import arms  # noqa: E402
import bands as B  # noqa: E402
import cabinet as cb  # noqa: E402
import goods  # noqa: E402
import kit as K  # noqa: E402
import works  # noqa: E402

W, H = 720, 376
FRAMES = int(cb.args()[cb.args().index("--frames") + 1]) if "--frames" in cb.args() else 32
SAMPLES = int(cb.args()[cb.args().index("--samples") + 1]) if "--samples" in cb.args() else 24


# ── Framework ──────────────────────────────────────────────────────────────
def setup(world=(0.05, 0.035, 0.025), strength=0.4):
    cb.reset_scene(W, SAMPLES)
    B.reset()
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = W, H
    sc.render.film_transparent = False
    sc.frame_start, sc.frame_end = 1, FRAMES
    sc.render.fps = 16
    bg = sc.world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (*world, 1)
    bg.inputs["Strength"].default_value = strength
    # Standard view keeps fire orange and colours saturated (AgX pushes hot reds to pink).
    try:
        sc.view_settings.view_transform = "Standard"
        sc.view_settings.look = "None"
        sc.view_settings.exposure = -0.2
    except TypeError:
        pass
    return sc


def camera(loc=(0, -6.2, 2.4), target=(0, 0, 0.7), lens=40):
    from mathutils import Vector
    cd = bpy.data.cameras.new("cam")
    cd.lens = lens
    cam = bpy.data.objects.new("cam", cd)
    bpy.context.scene.collection.objects.link(cam)
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    return cam


def area(name, loc, energy, color=(1, 0.85, 0.65), size=3, target=(0, 0, 0.5)):
    from mathutils import Vector
    L = bpy.data.lights.new(name, "AREA")
    L.energy, L.color, L.size = energy, color, size
    o = bpy.data.objects.new(name, L)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    return o


def point(name, loc, energy, color=(1.0, 0.5, 0.2), radius=0.2):
    L = bpy.data.lights.new(name, "POINT")
    L.energy, L.color, L.shadow_soft_size = energy, color, radius
    o = bpy.data.objects.new(name, L)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    return o


def floor(mat, size=30):
    bpy.ops.mesh.primitive_plane_add(size=size, location=(0, 0, 0))
    return cb.assign(bpy.context.active_object, mat)


def wall(mat, y=3.0, w=30, h=12):
    o = cb.box("wall", (w, 0.2, h), loc=(0, y, h / 2))
    return cb.assign(o, mat)


def emissive(name, color, strength):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (0.04, 0.02, 0.01, 1)
    bsdf.inputs["Emission Color"].default_value = (*color, 1)
    bsdf.inputs["Emission Strength"].default_value = strength
    return m


def stone():
    return goods.rock((0.22, 0.2, 0.18))


def keys(obj, path, values, index=-1):
    """Key [values] evenly over the loop; the first value closes the loop."""
    n = len(values)
    for i, v in enumerate(values + [values[0]]):
        f = 1 + round(i * FRAMES / n)
        if index >= 0:
            getattr(obj, path)[index] = v
            obj.keyframe_insert(path, index=index, frame=f)
        else:
            setattr(obj, path, v)
            obj.keyframe_insert(path, frame=f)


def wave_loop(obj, height=0.08, width=1.2, speed=None):
    """Animated wave modifier that loops seamlessly."""
    w = obj.modifiers.new("wave", "WAVE")
    w.height, w.width, w.narrowness = height, width, 1.5
    w.use_normal = False
    w.speed = speed if speed is not None else width / FRAMES * 2
    w.time_offset = 0
    return w


def flicker(light, base, seed=1, amount=0.25):
    rnd = random.Random(seed)
    vals = [base * (1 - amount + rnd.random() * amount * 2) for _ in range(8)]
    keys(light.data, "energy", vals)


def pivot(objs, loc):
    root = K.group(objs)
    root.location = loc
    for o in objs:
        if o.parent is root:
            o.location = (o.location.x - loc[0], o.location.y - loc[1], o.location.z - loc[2])
    return root


def render(scene_id):
    out = os.path.join(cb.OUT, "scenes", scene_id, "")
    os.makedirs(out, exist_ok=True)
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(animation=True)
    print("SCENE", scene_id)


# ── Shared materials & environments ───────────────────────────────────────
def linear(obj_or_data):
    ad = obj_or_data.animation_data
    if ad and ad.action:
        for fc in getattr(ad.action, "fcurves", []):
            for kp in fc.keyframe_points:
                kp.interpolation = "LINEAR"


def water_mat(name, color=(0.02, 0.14, 0.2), cycles=1):
    """Glossy water whose wave bumps advance exactly `cycles` periods per loop."""
    m = cb.solid(name, color, 0.04, coat=0.4)
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    coord = nt.nodes.new("ShaderNodeTexCoord")
    add = None
    for k, (scale, direction) in enumerate(((1.6, "X"), (2.7, "Y"), (4.3, "DIAGONAL"))):
        w = nt.nodes.new("ShaderNodeTexWave")
        w.wave_type = "BANDS"
        w.bands_direction = direction
        w.inputs["Scale"].default_value = scale
        w.inputs["Distortion"].default_value = 1.5
        nt.links.new(coord.outputs["Object"], w.inputs["Vector"])
        for i, val in ((0, 0.0), (1, math.tau * cycles * (1 if k % 2 == 0 else -1))):
            w.inputs["Phase Offset"].default_value = val
            w.inputs["Phase Offset"].keyframe_insert("default_value", frame=1 + i * FRAMES)
        if add is None:
            add = w.outputs["Fac"]
        else:
            mth = nt.nodes.new("ShaderNodeMath")
            mth.operation = "ADD"
            nt.links.new(add, mth.inputs[0])
            nt.links.new(w.outputs["Fac"], mth.inputs[1])
            add = mth.outputs[0]
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.35
    nt.links.new(add, bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    if nt.animation_data and nt.animation_data.action:
        for fc in nt.animation_data.action.fcurves:
            for kp in fc.keyframe_points:
                kp.interpolation = "LINEAR"
    return m


def brick_mat(name="brick"):
    m = cb.solid(name, (0.35, 0.2, 0.12), 0.85)
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    br = nt.nodes.new("ShaderNodeTexBrick")
    br.inputs["Color1"].default_value = (0.32, 0.17, 0.1, 1)
    br.inputs["Color2"].default_value = (0.24, 0.13, 0.08, 1)
    br.inputs["Mortar"].default_value = (0.36, 0.31, 0.25, 1)
    br.inputs["Scale"].default_value = 1.1
    br.inputs["Mortar Size"].default_value = 0.025
    coord = nt.nodes.new("ShaderNodeTexCoord")
    nt.links.new(coord.outputs["Object"], br.inputs["Vector"])
    nt.links.new(br.outputs["Color"], bsdf.inputs["Base Color"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.4
    nt.links.new(br.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def planks_mat(name="planks"):
    m = cb.wood(name, (0.09, 0.05, 0.025), (0.24, 0.14, 0.07), ring_scale=14, roughness=0.6, coat=0.1)
    return m


def interior(light=1.0):
    """Workshop corner: plank floor, brick wall, window shaft, stocked shelf."""
    setup((0.03, 0.022, 0.016), 0.18)
    floor(planks_mat())
    wall(brick_mat(), 2.6)
    side = cb.box("side_wall", (0.2, 8, 8), loc=(-4.2, 0, 4))
    cb.assign(side, brick_mat("brick2"))
    shelf_mat = B.mat("wood", 3)
    for z in (2.2, 3.0):
        cb.assign(cb.bevel(cb.box(f"shelf{z}", (2.6, 0.45, 0.07), loc=(2.6, 2.3, z)), 0.01), shelf_mat)
    rnd = random.Random(3)
    for k, fam in enumerate(("storage_jar", "vase", "ledger", "ewer", "storage_jar", "silk_bolt")):
        objs, _ = goods.trade(fam, rnd.randint(1, 6))
        K.group(objs, loc=(1.6 + (k % 3) * 0.85, 2.3, 2.24 + (k // 3) * 0.8), scale=0.75)
    win = area("window", (-4.0, -0.6, 3.6), 900 * light, (1.0, 0.86, 0.66), 1.6, (0.4, 0.4, 0.6))
    area("bounce", (3, -5, 3), 70 * light, (0.7, 0.8, 1.0), 6, (0, 0, 1))
    return win


def exterior(sun_elev=35, sun_rot=-40, ground=(0.32, 0.25, 0.16), strength=0.9, terrain=True):
    sc = setup()
    wt = sc.world.node_tree
    sky = wt.nodes.new("ShaderNodeTexSky")
    try:
        sky.sky_type = "NISHITA"
        sky.sun_elevation = math.radians(sun_elev)
        sky.sun_rotation = math.radians(sun_rot)
        sky.air_density = 1.4
        sky.dust_density = 2.0
    except (TypeError, AttributeError):
        pass
    bg = wt.nodes["Background"]
    wt.links.new(sky.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.1 * strength
    if not terrain:
        sun = bpy.data.lights.new("sun", "SUN")
        sun.energy, sun.color = 2.0 * strength, (1.0, 0.88, 0.72)
        so = bpy.data.objects.new("sun", sun)
        sc.collection.objects.link(so)
        so.rotation_euler = (math.radians(90 - sun_elev), 0, math.radians(sun_rot))
        return sc
    g = goods.rock(ground, None, 0.95)
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=60, y_subdivisions=60, size=60)
    terrain = cb.assign(bpy.context.active_object, g)
    tex = bpy.data.textures.new("terrain", "CLOUDS")
    tex.noise_scale = 3
    d = terrain.modifiers.new("d", "DISPLACE")
    d.texture, d.strength = tex, 0.35
    rnd = random.Random(5)
    for k in range(7):
        hill = cb.sphere(f"hill{k}", rnd.uniform(3, 6), loc=(rnd.uniform(-16, 16), rnd.uniform(14, 24), -rnd.uniform(1, 3)), scale=(1.6, 1, 0.5))
        cb.assign(hill, goods.rock(tuple(c * 0.85 for c in ground), None, 0.95))
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy, sun.color, sun.angle = 2.3 * strength, (1.0, 0.88, 0.72), math.radians(3)
    so = bpy.data.objects.new("sun", sun)
    sc.collection.objects.link(so)
    so.rotation_euler = (math.radians(90 - sun_elev), 0, math.radians(sun_rot))
    return sc


def swing(objs, pivot_loc, angles, axis=1):
    root = pivot(objs, pivot_loc)
    keys(root, "rotation_euler", [math.radians(a) for a in angles], index=axis)
    return root


def spin(obj, axis=1, turns=1):
    obj.rotation_euler[axis] = 0
    obj.keyframe_insert("rotation_euler", index=axis, frame=1)
    obj.rotation_euler[axis] = math.tau * turns
    obj.keyframe_insert("rotation_euler", index=axis, frame=1 + FRAMES)
    linear(obj)


STRIKE = [-40, -40, -32, -14, 6, 3, -12, -30]


# ── Scenes ─────────────────────────────────────────────────────────────────
def forge():
    interior(0.7)
    steel = B.mat("metal", 3)
    anvil = [cb.assign(cb.bevel(cb.box("anvil_top", (1.4, 0.5, 0.3), loc=(0, 0, 1.0)), 0.04), steel),
             cb.assign(cb.bevel(cb.box("anvil_waist", (0.6, 0.36, 0.5), loc=(0, 0, 0.6)), 0.04), steel),
             cb.assign(cb.bevel(cb.box("anvil_foot", (1.0, 0.6, 0.3), loc=(0, 0, 0.18)), 0.04), steel)]
    horn = cb.lathe("horn", [(0, 0), (0.22, 0), (0, 0.6)])
    horn.rotation_euler = (0, math.radians(-90), 0)
    horn.location = (-0.7, 0, 1.02)
    cb.assign(horn, steel)
    cb.assign(cb.bevel(cb.box("bar", (0.9, 0.12, 0.06), loc=(0.1, 0, 1.2)), 0.02), emissive("hot", (1.0, 0.2, 0.0), 2.6))
    handle = cb.assign(cb.cylinder("handle", 0.035, 1.1, loc=(0.55, 0, 1.75), rot=(0, math.radians(70), 0)), B.mat("wood", 3))
    head = cb.assign(cb.bevel(cb.box("head", (0.18, 0.18, 0.34), loc=(0.15, 0, 1.6)), 0.03), B.mat("metal", 2))
    swing([handle, head], (1.1, 0, 1.95), STRIKE)
    hearth = [cb.assign(cb.bevel(cb.box(f"brick{k}", (0.42, 0.9, 0.22), loc=(-2.6 + (k % 4) * 0.44, 1.4, 0.11 + (k // 4) * 0.23)), 0.02), brick_mat()) for k in range(12)]
    coals = emissive("coals", (1.0, 0.12, 0.0), 2.4)
    for k in range(10):
        c = goods.lump(f"coal{k}", 0.13, seed=k, strength=0.5, subdiv=2)
        c.location = (-2.4 + (k % 4) * 0.36, 1.25 + (k // 4) * 0.22, 0.74)
        cb.assign(c, coals)
    fire = point("fire", (-1.95, 1.1, 1.3), 520)
    flicker(fire, 520, 3, 0.35)
    glow = point("glow", (0.1, -0.25, 1.4), 30, (1.0, 0.45, 0.1), 0.05)
    keys(glow.data, "energy", [25, 25, 30, 60, 220, 110, 50, 30])
    bucket = cb.lathe("bucket", [(0, 0), (0.28, 0), (0.33, 0.5), (0.3, 0.5), (0.25, 0.04), (0, 0.04)])
    bucket.location = (1.6, 0.6, 0)
    cb.assign(bucket, B.mat("wood", 2))
    camera((0.9, -4.4, 2.0), (-0.2, 0.4, 1.0), 34)
    render("forge")


def furnace():
    interior(0.35)
    kiln = cb.lathe("kiln", [(0, 0), (1.3, 0), (1.25, 1.2), (0.8, 2.0), (0.25, 2.4), (0.25, 2.8), (0, 2.8)])
    kiln.location = (-0.8, 1.0, 0)
    cb.assign(kiln, brick_mat())
    mouth = cb.cylinder("mouth", 0.42, 0.3, loc=(-0.8, -0.2, 0.8), rot=(math.radians(90), 0, 0))
    cb.assign(mouth, emissive("mouth", (1.0, 0.3, 0.04), 1.5))
    fire = point("fire", (-0.8, -0.6, 0.9), 600)
    flicker(fire, 600, 5, 0.3)
    bench = cb.assign(cb.bevel(cb.box("bench", (1.8, 0.8, 0.1), loc=(1.4, 0, 0.9)), 0.02), B.mat("wood", 3))
    for x in (0.6, 2.2):
        cb.assign(cb.box("leg", (0.08, 0.7, 0.9), loc=(x, 0, 0.45)), B.mat("wood", 3))
    for k, fam in enumerate(("ewer", "oil", "vase")):
        objs, _ = (goods.refined(fam, 4) if fam == "oil" else goods.trade(fam, 2 + k))
        K.group(objs, loc=(0.9 + k * 0.55, 0, 0.95), scale=0.8)
    bellows = cb.sphere("bellows", 0.35, loc=(0.2, -0.6, 0.5), scale=(1.4, 1, 0.45))
    cb.assign(bellows, B.mat("leather", 3))
    keys(bellows, "scale", [0.45, 0.3, 0.2, 0.35], index=2)
    camera((1.2, -4.8, 2.0), (0, 0.2, 0.9), 34)
    render("furnace")


def vats():
    interior(0.45)
    for k, (x, col) in enumerate(((-1.0, (0.5, 0.04, 0.03)), (1.0, (0.03, 0.06, 0.35)))):
        vat = cb.lathe(f"vat{k}", [(0, 0), (0.75, 0), (0.85, 0.9), (0.8, 0.95), (0.7, 0.06), (0, 0.06)])
        vat.location = (x, 0.4, 0)
        cb.assign(vat, B.mat("wood", 2))
        liq = cb.cylinder(f"liq{k}", 0.76, 0.02, loc=(x, 0.4, 0.82))
        cb.assign(liq, water_mat(f"dye{k}", col, 1))
        for b in range(3):
            cb.assign(cb.torus(f"hoop{k}{b}", 0.82 - b * 0.03, 0.02, loc=(x, 0.4, 0.2 + b * 0.3)), B.mat("metal", 2))
    paddle = [cb.assign(cb.cylinder("paddle", 0.03, 1.4, loc=(0.35, 0, 1.2), rot=(0, math.radians(20), 0)), B.mat("wood", 3)),
              cb.assign(cb.box("blade", (0.08, 0.2, 0.3), loc=(0.15, 0, 0.6)), B.mat("wood", 3))]
    root = pivot(paddle, (-1.0, 0.4, 0.8))
    spin(root, axis=2)
    cb.assign(cb.cylinder("rail", 0.03, 3.4, loc=(0, 1.6, 2.6), rot=(0, math.radians(90), 0)), B.mat("wood", 3))
    for k, band in enumerate((2, 3, 4, 5, 6)):
        cloth = cb.box(f"cloth{k}", (0.32, 0.02, 1.2), loc=(-1.4 + k * 0.7, 1.6, 2.0))
        cb.assign(cloth, B.mat("textile", band))
        keys(cloth, "rotation_euler", [math.radians(v) for v in (3, -3)] if k % 2 else [math.radians(v) for v in (-3, 3)], index=0)
    camera((0.4, -4.6, 2.4), (0, 0.4, 0.9), 34)
    render("vats")


def bench():
    interior(0.5)
    top = cb.assign(cb.bevel(cb.box("bench", (3.2, 1.0, 0.12), loc=(0, 0.4, 0.95)), 0.02), B.mat("wood", 3))
    for x in (-1.4, 1.4):
        cb.assign(cb.box("leg", (0.1, 0.9, 0.95), loc=(x, 0.4, 0.47)), B.mat("wood", 3))
    wheel, _ = goods.component("wheel", 3)
    root = wheel[0].parent
    root.location = (-0.6, 0.4, 1.55)
    root.rotation_euler = (math.radians(90), 0, 0)
    root.scale = (1.2, 1.2, 1.2)
    spin(root, axis=1)
    gear = cb.cylinder("gear", 0.32, 0.06, loc=(0.9, 0.3, 1.04))
    cb.assign(gear, B.trim(3))
    for k in range(12):
        a = k * math.tau / 12
        t = cb.box(f"tooth{k}", (0.08, 0.1, 0.06), loc=(0.36 * math.cos(a), 0.36 * math.sin(a), 0))
        t.rotation_euler = (0, 0, a)
        t.parent = gear
        cb.assign(t, B.trim(3))
    spin(gear, axis=2)
    for k, (fam, x) in enumerate((("compass", 0.3), ("khanjar", 1.5))):
        objs, view = (goods.instrument(fam, 4) if fam == "compass" else arms._blade(4, **arms.BLADES["khanjar"]))
        g = K.group(objs, loc=(x, 0.6, 1.03), scale=0.55)
        if view == "flat":
            g.rotation_euler = (math.radians(90), 0, 0.4)
    camera((0.3, -4.2, 2.5), (0.1, 0.4, 1.1), 34)
    render("bench")


def loom():
    interior(0.55)
    wood = B.mat("wood", 3)
    for x in (-1.5, 1.5):
        cb.assign(cb.box(f"post{x}", (0.14, 0.14, 2.2), loc=(x, 0.4, 1.1)), wood)
    cb.assign(cb.cylinder("beam_top", 0.08, 3.2, loc=(0, 0.4, 2.1), rot=(0, math.radians(90), 0)), wood)
    roll = cb.cylinder("cloth_roll", 0.18, 2.9, loc=(0, 0.0, 0.8), rot=(0, math.radians(90), 0))
    cb.assign(roll, B.mat("textile", 4))
    spin(roll, axis=1, turns=0.25)
    thread = cb.solid("warp", (0.85, 0.8, 0.68), 0.7)
    for k in range(40):
        x = -1.3 + k * 2.6 / 39
        cb.assign(K.tube(f"warp{k}", [(x, 0.4, 2.05), (x, 0.0, 0.95)], 0.006), thread)
    cloth = cb.box("woven", (2.8, 0.02, 0.5), loc=(0, 0.06, 1.05), rot=(math.radians(-40), 0, 0))
    cb.assign(cloth, B.mat("textile", 4))
    beater = cb.assign(cb.box("beater", (3.0, 0.08, 0.12), loc=(0, 0.25, 1.4)), wood)
    keys(beater, "location", [0.25, 0.25, 0.12, 0.25], index=1)
    shuttle = cb.assign(cb.sphere("shuttle", 0.09, loc=(-1.2, 0.2, 1.3), scale=(3, 1, 1)), B.mat("wood", 5))
    keys(shuttle, "location", [-1.2, 1.2], index=0)
    camera((0.6, -3.9, 1.9), (0, 0.3, 1.3), 34)
    render("loom")


def market():
    interior(0.6)
    table = cb.assign(cb.bevel(cb.box("table", (3.0, 1.4, 0.1), loc=(0, 0.3, 0.9)), 0.02), B.mat("wood", 3))
    cb.assign(cb.box("cloth", (2.6, 1.1, 0.02), loc=(0, 0.3, 0.96)), B.mat("textile", 4))
    led, _ = goods.trade("ledger", 5)
    K.group(led, loc=(-0.7, 0.2, 0.98), rot=(0, 0, 0.2), scale=1.3)
    gold = B.trim(5)
    for k in range(6):
        c = cb.assign(cb.cylinder(f"coin{k}", 0.12, 0.03, loc=(0.6, 0.0, 1.0 + k * 0.035)), gold)
        start = 1 + int(k * FRAMES / 7)
        c.location.z = 2.2
        c.keyframe_insert("location", index=2, frame=1)
        c.keyframe_insert("location", index=2, frame=start)
        c.location.z = 1.0 + k * 0.035
        c.keyframe_insert("location", index=2, frame=start + 3)
        c.keyframe_insert("location", index=2, frame=FRAMES)
    scale_post = cb.assign(cb.cylinder("post", 0.03, 0.7, loc=(1.1, 0.5, 1.3)), B.trim(3))
    beam = cb.assign(cb.box("beam", (0.9, 0.04, 0.04), loc=(1.1, 0.5, 1.65)), B.trim(3))
    pans = [cb.assign(cb.lathe(f"pan{x}", [(0, 0), (0.16, 0), (0.2, 0.05), (0, 0.05)]), B.trim(3)) for x in (0, 1)]
    pans[0].location, pans[1].location = (0.7, 0.5, 1.35), (1.5, 0.5, 1.35)
    root = pivot([beam] + pans, (1.1, 0.5, 1.65))
    keys(root, "rotation_euler", [math.radians(v) for v in (-6, 6)], index=1)
    quill, _ = goods.refined("ink", 4)
    K.group(quill, loc=(-0.1, 0.6, 0.98), scale=0.9)
    camera((0.3, -3.6, 2.6), (0.1, 0.4, 1.0), 34)
    render("market")


def vein_rock():
    m = cb.solid("vein_rock", (0.13, 0.115, 0.1), 0.85)
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = 3.0
    n.inputs["Detail"].default_value = 10
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.64, 0.67
    ramp.color_ramp.elements[0].color = (0.13, 0.115, 0.1, 1)
    ramp.color_ramp.elements[1].color = (0.85, 0.55, 0.2, 1)
    nt.links.new(n.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(ramp.outputs["Alpha"], bsdf.inputs["Metallic"])
    b = nt.nodes.new("ShaderNodeTexNoise")
    b.inputs["Scale"].default_value = 18
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.5
    nt.links.new(b.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def mine():
    setup((0.02, 0.018, 0.015), 0.12)
    rock_m = vein_rock()
    floor(goods.rock((0.12, 0.1, 0.08)))
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=160, y_subdivisions=100, size=1, location=(0, 1.6, 2.0), rotation=(math.radians(90), 0, 0))
    face = bpy.context.active_object
    face.scale = (8, 5, 1)
    t = bpy.data.textures.new("rockface", "CLOUDS")
    t.noise_scale = 0.09
    dm = face.modifiers.new("d", "DISPLACE")
    dm.texture, dm.strength = t, 0.09
    cb.assign(face, rock_m)
    for x in (-2.2, 2.2):
        cb.assign(cb.box(f"prop{x}", (0.22, 0.22, 3.2), loc=(x, 0.9, 1.6)), B.mat("wood", 2))
    cb.assign(cb.box("lintel", (4.8, 0.26, 0.26), loc=(0, 0.9, 3.25)), B.mat("wood", 2))
    for k in range(6):
        ch = goods.lump(f"ore{k}", 0.2, seed=k, strength=0.5)
        ch.location = (-1.2 + k * 0.45, 0.6, 0.08)
        cb.assign(ch, rock_m)
    shaft = cb.assign(cb.cylinder("pick_shaft", 0.04, 1.3, loc=(0.55, 0.7, 1.9), rot=(0, math.radians(60), 0)), B.mat("wood", 3))
    head = cb.bevel(cb.box("pick_head", (0.95, 0.08, 0.1), loc=(-0.02, 0.7, 1.58), rot=(0, math.radians(60), 0)), 0.02)
    cb.assign(head, B.mat("metal", 3))
    swing([shaft, head], (1.15, 0.7, 1.5), [-35, -35, -25, -5, 12, 8, -10, -28])
    lamp = cb.assign(cb.lathe("lamp", [(0, 0), (0.12, 0), (0.14, 0.22), (0.05, 0.3), (0, 0.3)]), B.trim(2))
    lamp.location = (-1.6, 0.8, 2.6)
    cb.assign(cb.sphere("flame", 0.05, loc=(-1.6, 0.8, 2.72)), emissive("flame", (1.0, 0.55, 0.12), 6))
    lantern = point("lantern", (-1.6, 0.6, 2.7), 220, (1.0, 0.6, 0.25), 0.08)
    flicker(lantern, 220, 9, 0.2)
    area("fill", (2.5, -4, 3), 60, (0.7, 0.8, 1.0), 4, (0, 1, 1.5))
    camera((0.8, -5.4, 1.9), (0, 1.0, 1.4), 32)
    render("mine")


def quarry():
    exterior(40, -30, (0.46, 0.34, 0.2), 0.55)
    for k in range(6):
        b = cb.bevel(cb.box(f"block{k}", (0.9, 0.7, 0.6), loc=(-2 + (k % 3) * 1.0, 1.4 + (k // 3) * 0.8, 0.3 + (k // 3) * 0.6)), 0.04)
        cb.assign(b, goods.rock((0.5, 0.37, 0.22)))
    work = cb.assign(cb.bevel(cb.box("work", (1.2, 0.8, 0.7), loc=(0.4, 0, 0.35)), 0.04), goods.rock((0.52, 0.38, 0.23)))
    chisel = cb.assign(cb.cylinder("chisel", 0.03, 0.4, loc=(0.4, 0, 0.9), rot=(0, math.radians(-15), 0)), B.mat("metal", 3))
    mallet = [cb.assign(cb.cylinder("mallet_h", 0.03, 0.6, loc=(0.9, 0, 1.4), rot=(0, math.radians(70), 0)), B.mat("wood", 3)),
              cb.assign(cb.cylinder("mallet_head", 0.12, 0.3, loc=(0.6, 0, 1.3), rot=(math.radians(90), 0, 0)), B.mat("wood", 5))]
    swing(mallet, (1.15, 0, 1.5), [-30, -30, -20, -2, 10, 6, -8, -22])
    camera((1.0, -3.8, 1.7), (0.2, 0.4, 0.8), 34)
    render("quarry")


def forest():
    exterior(45, -20, (0.2, 0.25, 0.12), 0.9)
    rnd = random.Random(11)
    leaves = [cb.solid(f"leaf{k}", c, 0.7, sheen=0.3) for k, c in enumerate(((0.05, 0.14, 0.03), (0.07, 0.18, 0.04), (0.1, 0.22, 0.05)))]
    bark = goods.rock((0.16, 0.1, 0.06))
    for k in range(9):
        x, y = rnd.uniform(-5, 5), rnd.uniform(3, 8)
        trunk = cb.lathe(f"trunk{k}", [(0.0, 0.0), (0.28, 0.0), (0.18, 1.5), (0.12, 3.2), (0.0, 3.2)])
        trunk.location = (x, y, 0)
        cb.assign(trunk, bark)
        crown = []
        for b in range(4):
            c = goods.lump(f"crown{k}_{b}", rnd.uniform(0.8, 1.1), seed=k * 7 + b, strength=0.35, scale=(1, 1, 0.75), subdiv=3)
            c.location = (x + rnd.uniform(-0.6, 0.6), y + rnd.uniform(-0.4, 0.4), 3.0 + b * 0.45)
            crown.append(cb.assign(c, leaves[(k + b) % 3]))
        root = pivot(crown, (x, y, 3.0))
        keys(root, "rotation_euler", [math.radians(v) for v in (-1.5, 1.5)], index=1)
    stump = cb.assign(cb.cylinder("stump", 0.45, 0.6, loc=(0, 0.4, 0.3)), goods.rock((0.25, 0.16, 0.09)))
    cb.assign(cb.cylinder("stump_top", 0.42, 0.02, loc=(0, 0.4, 0.61)), B.mat("wood", 4))
    log = cb.assign(cb.cylinder("log", 0.2, 0.9, loc=(0, 0.4, 0.82), rot=(0, math.radians(90), 0)), goods.rock((0.22, 0.14, 0.08)))
    axe = [cb.assign(cb.cylinder("axe_h", 0.035, 1.1, loc=(0.6, 0.4, 1.6), rot=(0, math.radians(65), 0)), B.mat("wood", 3)),
           cb.assign(K.outline("axe_b", [(0, 0), (0.25, 0.15), (0.25, -0.15)], 0.03, 0.01), B.mat("metal", 3))]
    axe[1].location = (0.1, 0.4, 1.4)
    axe[1].rotation_euler = (math.radians(90), 0, 0)
    swing(axe, (1.1, 0.4, 1.85), STRIKE)
    camera((0.8, -4.0, 1.8), (0, 0.8, 1.0), 34)
    render("forest")


def fields():
    exterior(50, -50, (0.3, 0.25, 0.13), 1.0)
    rnd = random.Random(2)
    greens = [cb.solid(f"leaf{k}", c, 0.6, sheen=0.4) for k, c in enumerate(((0.07, 0.2, 0.04), (0.1, 0.25, 0.05), (0.13, 0.28, 0.07)))]
    blossom = cb.solid("blossom", (0.85, 0.75, 0.78), 0.5)
    soil = goods.rock((0.28, 0.19, 0.1))
    for row in range(5):
        terrace = cb.box(f"terrace{row}", (12, 1.2, 0.3), loc=(0, row * 1.2, row * 0.3))
        cb.assign(terrace, soil)
        for k in range(11):
            cx, cz = -5.2 + k * 1.05 + rnd.uniform(-0.1, 0.1), row * 0.3 + 0.3
            bush = []
            for b in range(5):
                lf = goods.lump(f"leaf{row}_{k}_{b}", 0.22, seed=row * 50 + k * 5 + b, strength=0.35, scale=(1, 1, 0.8), subdiv=2)
                lf.location = (cx + rnd.uniform(-0.2, 0.2), row * 1.2 + rnd.uniform(-0.15, 0.15), cz + 0.15 + rnd.uniform(0, 0.35))
                bush.append(cb.assign(lf, greens[(b + k) % 3]))
            for b in range(3):
                bush.append(cb.assign(cb.sphere(f"bl{row}_{k}_{b}", 0.05, loc=(cx + rnd.uniform(-0.25, 0.25), row * 1.2 - 0.18, cz + 0.4 + rnd.uniform(0, 0.25))), blossom))
            root = pivot(bush, (cx, row * 1.2, cz))
            keys(root, "rotation_euler", [math.radians(v) for v in ((-3, 3) if (k + row) % 2 else (3, -3))], index=1)
    basket, _ = goods.raw("silk_farming", 10)
    K.group(basket, loc=(1.2, -1.0, 0.0), scale=1.2)
    camera((0, -5.5, 2.4), (0, 2.0, 0.9), 34)
    render("fields")


def water():
    exterior(35, -70, (0.25, 0.27, 0.16), 0.9)
    bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0.12))
    cb.assign(bpy.context.active_object, water_mat("river", (0.03, 0.13, 0.12), 1))
    reed = cb.solid("reed", (0.25, 0.32, 0.1), 0.6)
    rnd = random.Random(4)
    for k in range(40):
        x, y = rnd.uniform(-5, 5), rnd.uniform(2.5, 4)
        r = cb.assign(cb.cylinder(f"reed{k}", 0.015, rnd.uniform(0.6, 1.2), loc=(x, y, 0.4)), reed)
        keys(r, "rotation_euler", [math.radians(v) for v in ((-5, 5) if k % 2 else (5, -5))], index=1)
    boat, _ = goods.hull(3, length=1.4, beam=0.4, mast=False)
    root = K.group(boat)
    for o in boat:
        if o.name.startswith("cradle"):
            o.hide_render = True
    root.location = (0, 0, -0.08)
    keys(root, "rotation_euler", [math.radians(v) for v in (-3, 3)], index=0)
    keys(root, "location", [-0.08, -0.03], index=2)
    float_ = cb.assign(cb.sphere("float", 0.06, loc=(1.4, -0.4, 0.14)), cb.enamel("float_red", (0.6, 0.06, 0.03)))
    keys(float_, "location", [0.14, 0.1], index=2)
    camera((1.4, -3.8, 1.3), (0, 0.6, 0.3), 34)
    render("water")


def windmill():
    exterior(40, -30, (0.3, 0.32, 0.15), 1.0)
    objs, _ = works.structure("windmill", 3)
    root = objs[0].parent
    root.scale = (2.4, 2.4, 2.4)
    root.location = (0, 1.2, 0)
    blades = [o for o in objs if o.name.startswith("blade")]
    hub = cb.sphere("hub", 0.04, loc=(0, -0.26, 0.72))
    hub.parent = root
    for b in blades:
        b.parent = hub
        b.location = (b.location.x, b.location.y + 0.26, b.location.z - 0.72)
    spin(hub, axis=1, turns=-0.25)
    rnd = random.Random(8)
    for k in range(4):
        cl = cb.sphere(f"cloud{k}", 1.2, loc=(rnd.uniform(-8, 4), 14, rnd.uniform(6, 9)), scale=(2.4, 1, 0.7))
        cb.assign(cl, cb.solid(f"cloudm{k}", (0.95, 0.95, 0.95), 1.0, sss=0.3))
        keys(cl, "location", [cl.location.x, cl.location.x + 2.0], index=0)
    camera((0.5, -6.5, 2.0), (0, 1.0, 1.8), 34)
    render("windmill")


def voyage(scene_id="voyage", ships=1):
    exterior(25, -35, (0.2, 0.25, 0.3), 0.55, terrain=False)
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0.05))
    cb.assign(bpy.context.active_object, water_mat("sea", (0.02, 0.12, 0.2), 1))
    for k in range(ships):
        objs, _ = works.ship("baghlah_merchant" if k else "trading_dhow", 4)
        ship = objs[0].parent
        for o in objs:
            if o.name.startswith("cradle"):
                o.hide_render = True
        ship.scale = (1.8, 1.8, 1.8) if ships == 1 else (1.4, 1.4, 1.4)
        ship.location = ((-2.5 + 5 * k) if ships > 1 else 0, 1.5 * k, -0.35)
        keys(ship, "rotation_euler", [math.radians(v) for v in ((-4, 4) if k % 2 == 0 else (4, -4))], index=0)
        keys(ship, "location", [-0.33, -0.38], index=2)
    camera((2.0, -6.5, 1.5), (0, 0.5, 0.6), 34)
    render(scene_id)


def caravan():
    exterior(30, -25, (0.66, 0.5, 0.3), 1.0)
    sand = goods.rock((0.72, 0.55, 0.32), None, 0.95)
    period = 4.0
    strip = []
    for k in range(10):
        d = cb.sphere(f"dune{k}", 1.6, loc=(-18 + k * period, 5 + (k % 2) * 2, -0.6), scale=(1.6, 1, 0.45))
        cb.assign(d, sand)
        strip.append(d)
    root = K.group(strip)
    keys(root, "location", [0.0, period], index=0)
    linear(root)
    objs, _ = works.wagon("covered_wagon", 3)
    wroot = objs[0].parent
    wroot.rotation_euler = (0, 0, 0)
    wroot.scale = (1.6, 1.6, 1.6)
    keys(wroot, "location", [0.0, 0.02], index=2)
    rims = [o for o in objs if o.name.startswith(("rim", "hub", "sp", "tyre"))]
    camera((0.3, -5.2, 1.6), (0, 0.8, 0.7), 34)
    render("caravan")


def battle(scene_id, sea=False):
    if sea:
        voyage(scene_id, ships=0)
        return
    exterior(30, -45, (0.36, 0.3, 0.17), 0.85)
    for k, x in enumerate((-3.5, 3.5)):
        pole = cb.assign(cb.cylinder(f"pole{k}", 0.04, 3, loc=(x, 2.5, 1.5)), B.mat("wood", 3))
        flag = cb.box(f"flag{k}", (1.2, 0.02, 0.7), loc=(x + 0.62, 2.5, 2.6))
        flag.modifiers.new("sub", "SUBSURF").levels = 3
        wv = flag.modifiers.new("wave", "WAVE")
        wv.use_y, wv.height, wv.width = False, 0.08, 0.6
        wv.speed = 0.6 / FRAMES * 2
        cb.assign(flag, cb.cloth(f"flagm{k}", (0.45, 0.05, 0.03) if k else (0.05, 0.28, 0.22)))
        braz = cb.lathe(f"braz{k}", [(0, 0.9), (0.25, 1.1), (0.28, 1.2), (0, 1.2)])
        braz.location = (x * 0.7, 0.5, 0)
        cb.assign(braz, B.mat("metal", 2))
        fl = point(f"fl{k}", (x * 0.7, 0.5, 1.5), 140)
        flicker(fl, 140, 20 + k, 0.35)
    camera((0, -7.0, 2.4), (0, 1.5, 0.6), 34)
    render(scene_id)


ALL = {"forge": forge, "furnace": furnace, "vats": vats, "bench": bench, "loom": loom, "market": market,
       "mine": mine, "quarry": quarry, "forest": forest, "fields": fields, "water": water, "windmill": windmill,
       "voyage": voyage, "caravan": caravan,
       "battle_land": lambda: battle("battle_land"), "battle_sea": lambda: battle("battle_sea", True)}
wanted = [a for a in cb.args() if not a.startswith("--") and not a.isdigit()]
wanted = wanted[0].split(",") if wanted else list(ALL)
for n in wanted:
    ALL[n]()
