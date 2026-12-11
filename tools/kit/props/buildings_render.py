"""Preview renders of the buildings pack, made from the exported .glb files (so they show what
the game gets: shared textures, colour factors and the baked contact shading).

  python3 tools/kit/props/buildings_render.py OUT_DIR [--quick] [--only chapel,church] [--views hero,top,low,back]
  python3 tools/kit/props/buildings_render.py OUT_DIR --lineup
Neutral grey ground; the grey box beside each piece is 1.8 m tall (a person). Files that hold
several variants (child nodes) are shown with the variants spread out in a row.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
from textured_render import person  # noqa: E402
from wells_render import hook, shrink  # noqa: E402

DIR = os.path.join(C.GODOT, "kit", "props", "buildings")
MAN = json.load(open(os.path.join(C.GODOT, "data", "kit_buildings.json")))["groups"]["buildings"]
NAMES = list(MAN.keys())
VIEWS = {
    "hero": (0.62, -1.0, 0.42),      # three-quarter, a little above eye level
    "top": (0.3, -0.6, 1.4),         # city-builder camera
    "low": (0.25, -1.0, 0.12),       # near eye level
    "back": (-0.7, 1.0, 0.5),
    "side": (-1.0, -0.45, 0.3),
}
LINEUPS = {
    "lineup": ["store_house", "chapel", "church_rustic", "church"],
    "lineup_site": ["site_footing", "site_wall", "site_wall_top", "site_scaffold", "site_ladder", "site_rafters",
                    "site_props", "townsite_stake", "townsite_shaft", "townsite_stone", "townsite_coin"],
}


def shot(cam, objs, direction, path, lens=50, margin=0.03):
    bpy.context.view_layer.update()
    pts = []
    for o in objs:
        vs = list(o.data.vertices)
        pts += [o.matrix_world @ v.co for v in vs[::max(1, len(vs) // 3000)] if (o.matrix_world @ v.co).z > -0.05]
    C.aim_and_fit(cam, pts, direction, margin=margin, lens=lens)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def load(name, x=0.0, spread=True):
    """Import one file; returns (meshes, width used). Variants are spread out along x."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(DIR, name + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in new if o.parent is None]
    var = MAN[name].get("variants")
    width = MAN[name]["size_m"]["w"]
    if var and spread:
        kids = [o for o in new if o.parent in roots and o.name.split(".")[0] in var]
        cur = 0.0
        for k in kids:
            w = var[k.name.split(".")[0]]["size_m"]["w"]
            k.location.x += cur + w / 2
            cur += w + 0.5
        width = cur
        x -= width / 2
    for o in roots:
        o.location.x += x
    return [o for o in new if o.type == "MESH"], width


def scene(res, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cam = C.setup_render_scene(res, samples)
    sun = bpy.data.objects["Sun"]
    sun.rotation_euler = (math.radians(52), 0, math.radians(38))
    g = bpy.data.materials["_ground"].node_tree.nodes["Principled BSDF"]
    g.inputs["Base Color"].default_value = (0.42, 0.42, 0.41, 1)
    return cam


def main():
    out = sys.argv[1]
    quick = "--quick" in sys.argv
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else NAMES
    views = sys.argv[sys.argv.index("--views") + 1].split(",") if "--views" in sys.argv else ["hero"]
    os.makedirs(out, exist_ok=True)
    if "--lineup" in sys.argv:
        for lname, names in LINEUPS.items():
            names = [n for n in names if n in MAN]
            if not names:
                continue
            cam = scene((1800, 700) if not quick else (1200, 470), 28 if not quick else 10)
            objs, x = [], 0.0
            for n in names:
                w = max(MAN[n]["size_m"]["w"], 1.0)
                o, wu = load(n, x + w / 2)
                objs += o
                wu = max(wu, w)
                pr = person(x + wu + 0.5, -0.3 if lname == "lineup_site" else -3.0)
                pr.data.materials[0]["ao_hooked"] = True
                objs.append(pr)
                x += wu + (1.6 if lname == "lineup_site" else 3.0)
            hook()
            path = os.path.join(out, lname + ".jpg")
            shot(cam, objs, (0.25, -1.0, 0.36), path, lens=85, margin=0.01)
            shrink(path)
        return
    for n in only:
        big = MAN[n]["size_m"]["h"] > 2.5
        cam = scene((1600, 1100) if not quick else (1000, 690), 32 if not quick else 10)
        objs, wu = load(n)
        pr = person(-max(wu, MAN[n]["size_m"]["w"]) / 2 - 0.6, -MAN[n]["size_m"]["d"] / 2 - (0.6 if big else 0.0))
        pr.data.materials[0]["ao_hooked"] = True
        hook()
        for v in views:
            path = os.path.join(out, n + ("" if v == "hero" else "-" + v) + ".jpg")
            shot(cam, objs + [pr], VIEWS[v], path, lens=50, margin=0.03)
            shrink(path)


if __name__ == "__main__":
    main()
