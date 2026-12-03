"""Silk & Steel emblem: brass medallion, compass rose, enamel field, gilt lateen sail.
blender -b -P art/blender/emblem.py -- [size]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402

import bands as B  # noqa: E402
import cabinet as cb  # noqa: E402
import kit as K  # noqa: E402

size = int(cb.args()[0]) if cb.args() else 1024
cb.reset_scene(size, 160)
scene = bpy.context.scene
cb.studio(1.0)
scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.25
top = bpy.data.lights.new("top", "AREA")
top.energy = 140
top.size = 4
top_o = bpy.data.objects.new("top", top)
scene.collection.objects.link(top_o)
top_o.location = (-1.2, -1.5, 4)
for o in list(scene.objects):
    if o.name == "shadow_catcher":
        bpy.data.objects.remove(o)

brass = cb.metal("e_brass", (0.9, 0.58, 0.18), 0.26)
gilt = cb.metal("e_gilt", (1.0, 0.72, 0.25), 0.2, 0.05)
field = cb.solid("e_field", (0.34, 0.03, 0.02), 0.32, coat=0.25)
dark = cb.enamel("e_dark", (0.05, 0.03, 0.02))
objs = []
objs.append(cb.assign(cb.cylinder("disc", 1.0, 0.08, loc=(0, 0, 0)), brass))
objs.append(cb.assign(cb.torus("rim", 1.0, 0.05), gilt))
objs.append(cb.assign(cb.torus("rim2", 0.86, 0.02, loc=(0, 0, 0.04)), gilt))
for k in range(64):
    a = k * math.tau / 64
    L = 0.08 if k % 4 else 0.12
    objs.append(cb.assign(cb.box(f"tick{k}", (0.012, L, 0.01), loc=(math.sin(a) * (0.93 - L / 2), math.cos(a) * (0.93 - L / 2), 0.045), rot=(0, 0, -a)), dark))
objs.append(cb.assign(cb.cylinder("field", 0.8, 0.02, loc=(0, 0, 0.045)), field))
for k in range(16):
    a = k * math.tau / 16
    r = 0.78 if k % 4 == 0 else (0.6 if k % 2 == 0 else 0.42)
    w = 0.07 if k % 4 == 0 else 0.045
    ray = K.outline(f"ray{k}", [(-w, 0), (0, r), (w, 0)], 0.02, 0.004)
    ray.rotation_euler = (math.radians(90), 0, -a)
    ray.location.z = 0.06
    objs.append(cb.assign(ray, brass if k % 4 else gilt))
objs.append(cb.assign(cb.cylinder("hub", 0.2, 0.03, loc=(0, 0, 0.07)), field))
sail = K.outline("sail", [(-0.3, 0.22), (0.34, -0.36), (0.18, 0.24)], 0.03, 0.006)
sail.rotation_euler = (math.radians(90), 0, 0)
sail.location.z = 0.09
ivory = cb.enamel("e_ivory", (0.9, 0.84, 0.7))
objs.append(cb.assign(sail, ivory))
hull = K.outline("hull", [(-0.36, 0.26), (-0.24, 0.36), (0.26, 0.36), (0.36, 0.26)], 0.03, 0.006)
hull.rotation_euler = (math.radians(90), 0, 0)
hull.location.z = 0.09
objs.append(cb.assign(hull, gilt))

cam_data = bpy.data.cameras.new("cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = 2.16
cam = bpy.data.objects.new("cam", cam_data)
scene.collection.objects.link(cam)
cam.location = (0, 0, 5)
scene.camera = cam
cb.render(os.path.join(cb.OUT, "brand", "emblem.png"))
