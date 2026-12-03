"""Batch-bake icons from art/manifest.json.

blender -b -P art/blender/batch.py -- items [family,family,...] [--size 320] [--samples 48] [--force]
"""
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402

import arms  # noqa: E402
import bands  # noqa: E402
import cabinet as cb  # noqa: E402
import kit as K  # noqa: E402

BUILDER_MODULES = [arms]
for name in ("armour", "goods", "works", "units"):
    try:
        BUILDER_MODULES.append(__import__(name))
    except ImportError:
        pass

VIEWS = {"flat": dict(elevation_deg=62, azimuth_deg=-12, margin=1.04),
         "upright": dict(elevation_deg=20, azimuth_deg=-28, margin=1.08),
         "high": dict(elevation_deg=40, azimuth_deg=-25, margin=1.08)}


def opt(flag, default):
    a = cb.args()
    return a[a.index(flag) + 1] if flag in a else default


def build(entry):
    fam = entry.get("family") or entry["key"]
    for mod in BUILDER_MODULES:
        res = mod.build(fam, entry.get("band", 4)) if hasattr(mod, "build") else None
        if res is None and hasattr(mod, "build_entry"):
            res = mod.build_entry(entry)
        if res is not None:
            return res
    return None


def main():
    a = cb.args()
    job = a[0] if a else "items"
    only = set(a[1].split(",")) if len(a) > 1 and not a[1].startswith("--") else None
    size = int(opt("--size", 320))
    samples = int(opt("--samples", 48))
    force = "--force" in a
    manifest = json.load(open(os.path.join(cb.ROOT, "art", "manifest.json")))
    entries = manifest[job]
    if only:
        entries = [e for e in entries if (e.get("family") or e["key"]) in only or e["key"] in only]
    out_dir = os.path.join(cb.OUT, "icons")
    cb.reset_scene(size, samples)
    cb.studio(1.0)
    done = missing = 0
    t0 = time.time()
    for e in entries:
        path = os.path.join(out_dir, e["key"] + ".png")
        if os.path.exists(path) and not force:
            continue
        K.clear_models()
        res = build(e)
        if res is None:
            missing += 1
            print("MISSING", e["key"])
            continue
        objs, view = res
        if view == "flat" and all(o.parent is None for o in objs):
            K.lay_flat(objs)
        for c in list(bpy.data.objects):
            if c.type == "CAMERA":
                bpy.data.objects.remove(c, do_unlink=True)
        cb.frame(**VIEWS[view])
        cb.render(path)
        done += 1
    print(f"BATCH done={done} missing={missing} in {time.time() - t0:.0f}s")


main()
