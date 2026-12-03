"""Shared Blender helpers for the Cartographer's Cabinet look.

Run scripts headless:  blender -b -P art/blender/<script>.py -- <args>
Everything is procedural so any asset can be re-baked at any size.
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "out")


# ── Scene ───────────────────────────────────────────────────────────────────
def reset_scene(size=512, samples=96):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.refresh_devices()
    for kind in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = kind
            break
        except TypeError:
            continue
    for d in prefs.devices:
        d.use = d.type != "CPU"
    scene.cycles.device = "GPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 8
    scene.render.resolution_x = size
    scene.render.resolution_y = size
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    try:
        scene.view_settings.view_transform = "AgX"
        for look in ("AgX - Punchy", "AgX - Medium High Contrast"):
            try:
                scene.view_settings.look = look
                break
            except TypeError:
                continue
    except TypeError:
        scene.view_settings.view_transform = "Filmic"
    world = bpy.data.worlds.new("cabinet_world")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.32, 0.26, 0.2, 1)
    bg.inputs["Strength"].default_value = 0.12
    return scene


def studio(target_height=1.0, warm=True):
    """Warm lamplight key, cool rim, soft fill, shadow-catcher floor."""
    def area(name, loc, energy, color, size):
        light = bpy.data.lights.new(name, "AREA")
        light.energy = energy
        light.color = color
        light.size = size
        obj = bpy.data.objects.new(name, light)
        bpy.context.collection.objects.link(obj)
        obj.location = loc
        direction = Vector((0, 0, target_height * 0.45)) - obj.location
        obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        return obj

    s = target_height
    area("key", (-2.2 * s, -2.4 * s, 3.0 * s), 260 * s * s, (1.0, 0.82, 0.62) if warm else (1, 1, 1), 1.6 * s)
    area("rim", (2.4 * s, 2.0 * s, 2.2 * s), 220 * s * s, (0.72, 0.82, 1.0), 1.0 * s)
    area("fill", (2.6 * s, -2.2 * s, 1.0 * s), 45 * s * s, (1.0, 0.93, 0.85), 3.0 * s)
    bpy.ops.mesh.primitive_plane_add(size=20 * s, location=(0, 0, 0))
    floor = bpy.context.active_object
    floor.name = "shadow_catcher"
    floor.is_shadow_catcher = True


def camera(target_height=1.0, distance=4.2, elevation_deg=24, azimuth_deg=-32, lens=85, ortho=False, fit=1.0):
    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = lens
    if ortho:
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = 1.6 * target_height * fit
    cam = bpy.data.objects.new("cam", cam_data)
    bpy.context.collection.objects.link(cam)
    el, az = math.radians(elevation_deg), math.radians(azimuth_deg)
    d = distance * target_height * fit
    cam.location = (d * math.cos(el) * math.sin(az), -d * math.cos(el) * math.cos(az), d * math.sin(el) + target_height * 0.45)
    look = Vector((0, 0, target_height * 0.47)) - cam.location
    cam.rotation_euler = look.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    return cam


def frame(elevation_deg=24, azimuth_deg=-30, lens=85, margin=1.12):
    """Point a camera at every visible mesh, sized to fit the bounding sphere."""
    bpy.context.view_layer.update()
    pts = []
    for o in bpy.context.scene.objects:
        if o.type in {"MESH", "CURVE"} and not o.is_shadow_catcher:
            pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    center = (lo + hi) / 2
    radius = (hi - lo).length / 2
    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = lens
    cam = bpy.data.objects.new("cam", cam_data)
    bpy.context.collection.objects.link(cam)
    fov = 2 * math.atan(cam_data.sensor_width / (2 * lens))
    d = radius * margin / math.sin(fov / 2)
    el, az = math.radians(elevation_deg), math.radians(azimuth_deg)
    cam.location = center + Vector((d * math.cos(el) * math.sin(az), -d * math.cos(el) * math.cos(az), d * math.sin(el)))
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    return cam


def render(path):
    path = os.path.join(OUT, path) if not os.path.isabs(path) else path
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("RENDERED", path)


def args():
    return sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


# ── Geometry ────────────────────────────────────────────────────────────────
def lathe(name, profile, steps=72, smooth=True, angle=math.tau, start=0.0):
    """Revolve a list of (radius, z) points around Z (optionally a partial sweep)."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    verts = [bm.verts.new((r * math.cos(start), r * math.sin(start), z)) for r, z in profile]
    edges = [bm.edges.new((verts[i], verts[i + 1])) for i in range(len(verts) - 1)]
    full = abs(angle - math.tau) < 1e-6
    bmesh.ops.spin(bm, geom=verts + edges, cent=(0, 0, 0), axis=(0, 0, 1), angle=angle, steps=steps,
                   use_merge=full)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
    return obj


def bevel(obj, width=0.01, segments=3):
    m = obj.modifiers.new("bevel", "BEVEL")
    m.width = width
    m.segments = segments
    m.limit_method = "ANGLE"
    return obj


def subsurf(obj, levels=2):
    m = obj.modifiers.new("subsurf", "SUBSURF")
    m.levels = levels
    m.render_levels = levels
    return obj


def box(name, size, loc=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return o


def cylinder(name, r, depth, loc=(0, 0, 0), rot=(0, 0, 0), verts=48):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth, location=loc, rotation=rot, vertices=verts)
    o = bpy.context.active_object
    o.name = name
    return o


def torus(name, major, minor, loc=(0, 0, 0), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=loc, rotation=rot,
                                     major_segments=64, minor_segments=16)
    o = bpy.context.active_object
    o.name = name
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def sphere(name, r, loc=(0, 0, 0), scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=loc, segments=48, ring_count=24)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def assign(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    return obj


# ── Materials ───────────────────────────────────────────────────────────────
def _principled(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    return mat, nt, bsdf


def _set(bsdf, name, value):
    if name in bsdf.inputs:
        bsdf.inputs[name].default_value = value


def wood(name, dark, light, ring_scale=6.0, roughness=0.42, coat=0.35):
    """Turned-wood grain: wave rings broken by noise, with a lacquer coat."""
    mat, nt, bsdf = _principled(name)
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (1.0, 1.0, 0.18)
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 3.0
    noise.inputs["Detail"].default_value = 6.0
    wave = nt.nodes.new("ShaderNodeTexWave")
    wave.wave_type = "RINGS"
    wave.inputs["Scale"].default_value = ring_scale
    wave.inputs["Distortion"].default_value = 6.0
    wave.inputs["Detail"].default_value = 3.0
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*dark, 1)
    ramp.color_ramp.elements[1].color = (*light, 1)
    nt.links.new(coord.outputs["Object"], mapping.inputs["Vector"])
    nt.links.new(mapping.outputs["Vector"], wave.inputs["Vector"])
    nt.links.new(mapping.outputs["Vector"], noise.inputs["Vector"])
    mix = nt.nodes.new("ShaderNodeMath")
    mix.operation = "MULTIPLY_ADD"
    mix.inputs[1].default_value = 0.35
    nt.links.new(noise.outputs["Fac"], mix.inputs[0])
    nt.links.new(wave.outputs["Fac"], mix.inputs[2])
    nt.links.new(mix.outputs[0], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    _set(bsdf, "Roughness", roughness)
    _set(bsdf, "Coat Weight", coat)
    _set(bsdf, "Coat Roughness", 0.15)
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.08
    nt.links.new(wave.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def metal(name, color, roughness=0.28, wear=0.15):
    """Polished metal with subtle hand-worked roughness variation."""
    mat, nt, bsdf = _principled(name)
    _set(bsdf, "Base Color", (*color, 1))
    _set(bsdf, "Metallic", 1.0)
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 18.0
    noise.inputs["Detail"].default_value = 8.0
    rmap = nt.nodes.new("ShaderNodeMapRange")
    rmap.inputs["To Min"].default_value = roughness - wear * 0.5
    rmap.inputs["To Max"].default_value = roughness + wear
    nt.links.new(noise.outputs["Fac"], rmap.inputs["Value"])
    nt.links.new(rmap.outputs["Result"], bsdf.inputs["Roughness"])
    return mat


def watered_steel(name, base=(0.66, 0.67, 0.69), dark=(0.34, 0.35, 0.37), scale=28.0):
    """Wootz / pattern-welded steel: flowing banded pattern in colour and roughness."""
    mat, nt, bsdf = _principled(name)
    _set(bsdf, "Metallic", 1.0)
    coord = nt.nodes.new("ShaderNodeTexCoord")
    wave = nt.nodes.new("ShaderNodeTexWave")
    wave.wave_type = "BANDS"
    wave.bands_direction = "DIAGONAL"
    wave.inputs["Scale"].default_value = scale
    wave.inputs["Distortion"].default_value = 9.0
    wave.inputs["Detail"].default_value = 4.0
    wave.inputs["Detail Scale"].default_value = 1.2
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*dark, 1)
    ramp.color_ramp.elements[1].color = (*base, 1)
    nt.links.new(coord.outputs["Object"], wave.inputs["Vector"])
    nt.links.new(wave.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    rough = nt.nodes.new("ShaderNodeMapRange")
    rough.inputs["To Min"].default_value = 0.16
    rough.inputs["To Max"].default_value = 0.38
    nt.links.new(wave.outputs["Fac"], rough.inputs["Value"])
    nt.links.new(rough.outputs["Result"], bsdf.inputs["Roughness"])
    return mat


def solid(name, color, roughness=0.5, metallic=0.0, coat=0.0, sss=0.0, sheen=0.0, transmission=0.0, ior=1.45):
    mat, nt, bsdf = _principled(name)
    _set(bsdf, "Base Color", (*color, 1))
    _set(bsdf, "Roughness", roughness)
    _set(bsdf, "Metallic", metallic)
    _set(bsdf, "Coat Weight", coat)
    _set(bsdf, "Subsurface Weight", sss)
    _set(bsdf, "Subsurface Radius", (0.08, 0.05, 0.03))
    _set(bsdf, "Sheen Weight", sheen)
    _set(bsdf, "Transmission Weight", transmission)
    _set(bsdf, "IOR", ior)
    return mat


def leather(name, color=(0.28, 0.14, 0.06)):
    mat, nt, bsdf = _principled(name)
    _set(bsdf, "Base Color", (*color, 1))
    _set(bsdf, "Roughness", 0.62)
    _set(bsdf, "Sheen Weight", 0.2)
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 80.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.15
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


# Palette shared by every bake.
def library():
    return {
        "walnut": wood("walnut", (0.09, 0.045, 0.02), (0.24, 0.13, 0.06)),
        "boxwood": wood("boxwood", (0.33, 0.19, 0.07), (0.66, 0.46, 0.21), ring_scale=8),
        "ebony": wood("ebony", (0.012, 0.01, 0.009), (0.06, 0.045, 0.035), roughness=0.3, coat=0.6),
        "cedar": wood("cedar", (0.32, 0.12, 0.05), (0.58, 0.28, 0.12)),
        "brass": metal("brass", (0.86, 0.62, 0.27), 0.24),
        "bronze": metal("bronze", (0.62, 0.38, 0.17), 0.33),
        "copper": metal("copper", (0.85, 0.42, 0.25), 0.3),
        "iron": metal("iron", (0.33, 0.33, 0.34), 0.52, 0.2),
        "steel": metal("steel", (0.75, 0.76, 0.78), 0.2),
        "gilt": metal("gilt", (1.0, 0.76, 0.34), 0.18, 0.08),
        "silver": metal("silver", (0.93, 0.93, 0.95), 0.16),
        "watered": watered_steel("watered"),
        "bone": solid("bone", (0.9, 0.84, 0.7), 0.35, sss=0.25, coat=0.2),
        "leather": leather("leather"),
        "linen": solid("linen", (0.78, 0.7, 0.56), 0.85, sheen=0.6),
        "silk_red": solid("silk_red", (0.45, 0.05, 0.04), 0.4, sheen=0.9),
        "glass": solid("glass", (0.85, 0.95, 0.92), 0.02, transmission=1.0, ior=1.5),
        "porcelain": solid("porcelain", (0.93, 0.93, 0.9), 0.12, coat=0.6, sss=0.1),
    }


def cloth(name, color, sheen=0.8):
    mat, nt, bsdf = _principled(name)
    _set(bsdf, "Base Color", (*color, 1))
    _set(bsdf, "Roughness", 0.7)
    _set(bsdf, "Sheen Weight", sheen)
    _set(bsdf, "Sheen Tint", (1, 0.9, 0.8, 1))
    wave = nt.nodes.new("ShaderNodeTexWave")
    wave.inputs["Scale"].default_value = 40.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.05
    nt.links.new(wave.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def enamel(name, color):
    return solid(name, color, roughness=0.18, coat=0.8)
