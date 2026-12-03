"""Generic geometry helpers for batch builders."""
import math

import bmesh
import bpy
from mathutils import Vector

import cabinet as cb


def outline(name, pts, thickness, bevel=0.004, axis="Y"):
    """Extrude a 2D outline (x, z) by thickness along Y."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    verts = [bm.verts.new((x, 0, z)) for x, z in pts]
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
    if bevel:
        cb.bevel(obj, bevel, 2)
    return obj


def tube(name, pts, radius, res=12, closed=False):
    """A round tube following points (rope, bow limbs, straps, pipes)."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = radius
    cu.bevel_resolution = 4
    cu.use_fill_caps = True
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for p, co in zip(sp.points, pts):
        p.co = (*co, 1)
    sp.use_cyclic_u = closed
    obj = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(obj)
    return obj


def arc(cx, cz, r, a0, a1, n=24, y=0.0):
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), y, cz + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def group(objs, loc=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    root = bpy.data.objects.new("grp", None)
    bpy.context.collection.objects.link(root)
    for o in objs:
        if o.parent is None:
            o.parent = root
    root.location = loc
    root.rotation_euler = rot
    root.scale = (scale, scale, scale)
    return root


def lay_flat(objs, angle_deg=35, lift=0.03):
    """Lay an object built in the XZ plane flat on the table, diagonally."""
    return group(objs, loc=(0, 0, lift), rot=(math.radians(90), 0, math.radians(angle_deg)))


def clear_models():
    for o in list(bpy.context.scene.objects):
        if o.type in {"LIGHT"} or getattr(o, "is_shadow_catcher", False):
            continue
        bpy.data.objects.remove(o, do_unlink=True)
    for block in (bpy.data.meshes, bpy.data.curves):
        for d in list(block):
            if d.users == 0:
                block.remove(d)


def rivets(mat, pts, r=0.012):
    return [cb.assign(cb.sphere(f"rivet{i}", r, loc=p), mat) for i, p in enumerate(pts)]


def ring_pts(r, z, n):
    return [(r * math.cos(i * math.tau / n), r * math.sin(i * math.tau / n), z) for i in range(n)]
