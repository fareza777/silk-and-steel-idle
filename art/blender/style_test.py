"""Style proof: one token, one blade, one instrument."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402

import cabinet as cb  # noqa: E402
import pieces  # noqa: E402

# Token: Red-Sand Raider vanguard.
cb.reset_scene(512, 128)
m = cb.library()
red = cb.enamel("enamel_red", (0.5, 0.06, 0.04))
cb.studio(1.1)
pieces.token(m["ebony"], m["boxwood"], m["steel"], m["iron"], m["brass"], prop="vanguard",
         prop_mats=dict(face=red, boss=m["brass"], rim=m["brass"], shaft=m["walnut"], head=m["steel"]),
             cloak_mat=cb.cloth("cloak_red", (0.32, 0.05, 0.04)))
cb.frame(elevation_deg=16, azimuth_deg=-28)
cb.render("style/token_vanguard.png")

# Blade: watered-steel scimitar on the table.
cb.reset_scene(512, 128)
m = cb.library()
cb.studio(0.6)
objs = pieces.scimitar(m["watered"], m["brass"], m["leather"])
root = bpy.data.objects.new("root", None)
bpy.context.collection.objects.link(root)
for o in objs:
    o.parent = root
root.rotation_euler = (math.radians(90), 0, math.radians(35))
root.location = (-0.35, 0.15, 0.03)
cb.frame(elevation_deg=60, azimuth_deg=-10, margin=1.0)
cb.render("style/scimitar_watered.png")

# Instrument: brass compass.
cb.reset_scene(512, 128)
m = cb.library()
cb.studio(0.5)
pieces.compass(m["brass"], m["bone"], [cb.enamel("needle_red", (0.55, 0.05, 0.03)), m["steel"]], m["glass"])
cb.frame(elevation_deg=46, azimuth_deg=-20)
cb.render("style/compass_brass.png")
