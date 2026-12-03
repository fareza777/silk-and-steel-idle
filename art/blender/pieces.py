"""Builders for Cabinet miniatures: unit tokens and museum-style items."""
import math

import bmesh
import bpy

import cabinet as cb


# ── Unit tokens ─────────────────────────────────────────────────────────────
BASE_PROFILE = [(0, 0), (0.46, 0), (0.485, 0.015), (0.49, 0.05), (0.47, 0.07), (0.44, 0.085),
                (0.42, 0.1), (0.38, 0.115), (0.33, 0.12), (0, 0.12)]
BODY_PROFILE = [(0.0, 0.12), (0.31, 0.12), (0.30, 0.16), (0.27, 0.24), (0.22, 0.38), (0.18, 0.52),
                (0.165, 0.6), (0.18, 0.635), (0.2, 0.655), (0.19, 0.675), (0.12, 0.69), (0.09, 0.71), (0.0, 0.71)]
HELM_PROFILE = [(0.0, 1.0), (0.015, 0.985), (0.05, 0.95), (0.1, 0.9), (0.13, 0.84), (0.145, 0.78),
                (0.15, 0.745), (0.0, 0.745)]
AVENTAIL_PROFILE = [(0.152, 0.75), (0.158, 0.72), (0.17, 0.69), (0.19, 0.665), (0.0, 0.665)]


CLOAK_PROFILE = [(0.215, 0.665), (0.24, 0.6), (0.27, 0.48), (0.31, 0.32), (0.34, 0.18), (0.35, 0.13)]


def token(base_mat, body_mat, helm_mat, mail_mat, trim_mat, prop=None, prop_mats=None, cloak_mat=None):
    """A carved, faceless expedition piece. Returns the top object list."""
    objs = [cb.assign(cb.lathe("base", BASE_PROFILE), base_mat)]
    if cloak_mat is not None:
        cloak = cb.lathe("cloak", CLOAK_PROFILE, steps=48, angle=math.radians(230), start=math.radians(-25))
        sol = cloak.modifiers.new("thick", "SOLIDIFY")
        sol.thickness = 0.012
        objs.append(cb.assign(cloak, cloak_mat))
    objs.append(cb.assign(cb.torus("base_ring", 0.488, 0.012, loc=(0, 0, 0.045)), trim_mat))
    objs.append(cb.assign(cb.lathe("body", BODY_PROFILE), body_mat))
    objs.append(cb.assign(cb.torus("belt", 0.205, 0.016, loc=(0, 0, 0.43)), trim_mat))
    objs.append(cb.assign(cb.lathe("aventail", AVENTAIL_PROFILE), mail_mat))
    objs.append(cb.assign(cb.lathe("helm", HELM_PROFILE), helm_mat))
    objs.append(cb.assign(cb.torus("brim", 0.152, 0.012, loc=(0, 0, 0.752)), trim_mat))
    objs.append(cb.assign(cb.sphere("finial", 0.022, loc=(0, 0, 1.005)), trim_mat))
    if prop:
        objs += PROPS[prop](**(prop_mats or {}))
    return objs


def _shield(face, boss, rim, **_):
    s = cb.cylinder("shield", 0.2, 0.035, loc=(-0.17, -0.2, 0.42), rot=(math.radians(80), 0, math.radians(-25)))
    cb.bevel(s, 0.01)
    r = cb.torus("shield_rim", 0.2, 0.012, loc=s.location, rot=s.rotation_euler)
    b = cb.sphere("shield_boss", 0.05, loc=(-0.176 - 0.004, -0.218, 0.423), scale=(1, 0.6, 1))
    b.rotation_euler = s.rotation_euler
    return [cb.assign(s, face), cb.assign(r, rim), cb.assign(b, boss)]


def _spear(shaft, head, **_):
    p = cb.cylinder("spear_shaft", 0.018, 1.15, loc=(0.25, -0.05, 0.6))
    h = bpy.ops.mesh.primitive_cone_add(radius1=0.045, depth=0.2, location=(0.25, -0.05, 1.27), vertices=4)
    h = bpy.context.active_object
    h.scale = (1, 0.3, 1)
    return [cb.assign(p, shaft), cb.assign(h, head)]


def _vanguard(face, boss, rim, shaft, head):
    return _shield(face, boss, rim) + _spear(shaft, head)


PROPS = {"vanguard": _vanguard, "shield": _shield, "spear": _spear}


# ── Items ───────────────────────────────────────────────────────────────────
def _extrude_outline(name, outline, thickness, bevel_w=0.004):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    verts = [bm.verts.new((x, 0, z)) for x, z in outline]
    face = bm.faces.new(verts)
    ext = bmesh.ops.extrude_face_region(bm, geom=[face])
    moved = [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=moved, vec=(0, thickness, 0))
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, -thickness / 2, 0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    cb.bevel(obj, bevel_w, 2)
    return obj


def scimitar(blade_mat, guard_mat, grip_mat, length=1.0, curve=0.16, width=0.075):
    """A curved sabre laid on its side; hilt at the origin, blade along +X."""
    edge, spine = [], []
    n = 40
    for i in range(n + 1):
        t = i / n
        x = length * t
        z = curve * t * t
        w = width * (1 - 0.35 * t) * (1 if t < 0.82 else max(0.0, (1 - t) / 0.18) ** 0.8)
        spine.append((x, z + w * 0.45))
        edge.append((x, z - w * 0.55))
    outline = edge + spine[::-1][1:]
    blade = _extrude_outline("blade", outline, 0.014, 0.003)
    objs = [cb.assign(blade, blade_mat)]
    guard = cb.box("guard", (0.03, 0.05, 0.2), loc=(-0.01, 0, 0.0))
    cb.bevel(guard, 0.008)
    grip = cb.cylinder("grip", 0.022, 0.2, loc=(-0.12, 0, -0.02), rot=(0, math.radians(95), 0))
    pommel = cb.sphere("pommel", 0.035, loc=(-0.23, 0, -0.035), scale=(1.2, 1, 1))
    objs += [cb.assign(guard, guard_mat), cb.assign(grip, grip_mat), cb.assign(pommel, guard_mat)]
    return objs


def compass(case_mat, face_mat, needle_mats, glass_mat):
    body = cb.lathe("case", [(0, 0), (0.36, 0), (0.385, 0.02), (0.39, 0.1), (0.375, 0.13), (0.35, 0.14),
                             (0.33, 0.13), (0.33, 0.11), (0, 0.11)])
    face = cb.cylinder("face", 0.33, 0.01, loc=(0, 0, 0.112))
    pivot = cb.sphere("pivot", 0.018, loc=(0, 0, 0.135))
    diamond = [(0, 0), (0.03, 0.13), (0, 0.27), (-0.03, 0.13)]
    north = _extrude_outline("north", [(x, z) for x, z in diamond], 0.008, 0.002)
    north.rotation_euler = (math.radians(90), 0, 0)
    north.location = (0, 0.0, 0.128)
    south = _extrude_outline("south", [(x, -z) for x, z in diamond][::-1], 0.008, 0.002)
    south.rotation_euler = (math.radians(90), 0, 0)
    south.location = (0, 0.0, 0.128)
    lid = cb.cylinder("lid", 0.335, 0.012, loc=(0, 0, 0.145))
    ring = cb.torus("bail", 0.07, 0.012, loc=(0, 0.42, 0.07), rot=(0, math.radians(90), 0))
    marks = []
    for k in range(16):
        a = k * math.tau / 16
        r0 = 0.27 if k % 4 else 0.24
        m = cb.box(f"mark{k}", (0.006, 0.31 - r0 + 0.02, 0.004), loc=(math.sin(a) * (r0 + 0.31) / 2,
                                                                     math.cos(a) * (r0 + 0.31) / 2, 0.118),
                   rot=(0, 0, -a))
        marks.append(cb.assign(m, case_mat))
    return [cb.assign(body, case_mat), cb.assign(face, face_mat), cb.assign(pivot, case_mat),
            cb.assign(north, needle_mats[0]), cb.assign(south, needle_mats[1]), cb.assign(lid, glass_mat),
            cb.assign(ring, case_mat)] + marks
