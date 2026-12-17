"""Borgo buildings pack 8 (18 Dec 2026, plan Z1): a placeholder lighthouse. Made the same way as packs 2 to 7.

  lighthouse   a plain tapering tower on a flat stone base (Adam's picture docs/reference/placeholder-models/
               z1-lighthouse-USE-THIS.png, made with Gemini): pale weathered plaster over stone, a band of dressed stone
               at the foot, an arched plank door in a stone surround, small arched windows climbing round it, a ring
               of stone corbels under an iron-railed gallery, a stone lamp-room base, a glazed lantern with iron
               glazing bars, a dark metal dome with a ball, and a plain arrow weathervane (no letters). About 8.5 m to
               the dome, sized to two and a half to three of the game's house storeys. Looks only: no light.
               Modelled simply here: no image-to-3D tool can be used in the cloud workspace (Claude's pick, as the
               plan allows). The railing and the lamp room are simple solid shapes that read from the game camera.

Blender axes: X right, front faces -Y (= +Z in Godot), Z up.
Run:  python3 tools/kit/props/buildings8.py
Writes godot/kit/props/buildings/lighthouse.glb and godot/data/kit_buildings8.json.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings3 as B3  # noqa: E402,F401  (imports packs 1 and 2 and bpy)
from buildings2 import B, C, BPart, rod  # noqa: E402
from common import M  # noqa: E402

GROUP = "buildings8"
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings8.json")

B.MATS.update({
    "BldLampGlass": dict(factor=(0.55, 0.62, 0.62), rough=0.1, tile=1.0, src="flat colour (lantern glass)"),
    "BldDome": dict(factor=(0.24, 0.25, 0.24), rough=0.55, metal=0.4, tile=1.0, src="flat colour (dark weathered metal)"),
})

BASE_R, BASE_H = 1.95, 0.45          # the flat stone base
R0, R1 = 1.55, 1.18                  # the tower: radius at the foot and the top
Z0, Z1 = BASE_H, 5.65                # the tower's plaster from the base to the corbels
GAL_Z = 6.0                          # the gallery's deck


def tower_r(z):
    return R0 + (R1 - R0) * (z - Z0) / (Z1 - Z0)


def set_height(top):
    """Two heights (Adam, 17 Dec 2026): 12 m when built, 19.4 m after the free upgrade. top = metres to the vane's tip."""
    global Z1, R1, GAL_Z
    Z1 = top - 3.1
    R1 = 1.18 if top < 15 else 1.0
    GAL_Z = Z1 + 0.35


def lighthouse_12(parent, rng):
    set_height(12.0)
    return lighthouse(parent, rng, "lighthouse")


def lighthouse_19(parent, rng):
    set_height(19.4)
    return lighthouse(parent, rng, "lighthouse_tall")


def lighthouse(parent, rng, name="lighthouse"):
    p = BPart(name)
    p.bevel_min = 0.02
    # base and the foot band of dressed stone
    p.cyl("BldPlinth", BASE_R, BASE_H, segs=20, m=M((0, 0, 0)))
    p.box("BldStone", (-0.55, -BASE_R - 0.45, 0.0), (0.55, -BASE_R + 0.1, 0.18), bevel=0.02)       # the door step
    p.cyl("BldStone", R0 + 0.04, 0.9, segs=20, m=M((0, 0, BASE_H)), r2=tower_r(BASE_H + 0.9) + 0.04)
    # the plastered tower
    p.cyl("BldPlasterCream", tower_r(BASE_H + 0.9), Z1 - (BASE_H + 0.9), segs=20, m=M((0, 0, BASE_H + 0.9)), r2=R1)
    # patches of stone showing through the plaster
    for k in range(int(7 * (Z1 - 1.6) / 4.0)):
        a = rng.uniform(0, 2 * math.pi)
        z = rng.uniform(1.6, Z1 - 0.7)
        r = tower_r(z)
        w, h = rng.uniform(0.35, 0.7), rng.uniform(0.25, 0.45)
        p.box("BldStone", (-w / 2, -0.04, -h / 2), (w / 2, 0.03, h / 2),
              m=M((math.cos(a) * r, math.sin(a) * r, z), (0, 0, a + math.pi / 2)))
    # the door: plank door in an arched stone surround, on the front (-Y)
    dr = tower_r(BASE_H + 0.8)
    p.box("BldStone", (-0.55, -0.12, 0.0), (0.55, 0.05, 1.95), bevel=0.02, m=M((0, -dr, BASE_H)))
    p.box("BldTimber", (-0.38, -0.16, 0.0), (0.38, -0.08, 1.6), m=M((0, -dr, BASE_H)))
    p.cyl("BldTimber", 0.38, 0.08, segs=10, m=M((0, -dr - 0.12, BASE_H + 1.6), (math.pi / 2, 0, 0)))
    # small arched windows climbing round the tower
    nw = max(4, int((Z1 - 2.2) / 1.05) + 1)
    wins = [(-90 + 40 + k * 110, 2.2 + k * (Z1 - 0.7 - 2.2) / (nw - 1)) for k in range(nw)]
    for k, (a_deg, z) in enumerate(wins):
        a = math.radians(a_deg)
        r = tower_r(z)
        mm = M((math.cos(a) * r, math.sin(a) * r, z), (0, 0, a + math.pi / 2))
        p.box("BldStone", (-0.27, -0.06, -0.42), (0.27, 0.06, 0.42), bevel=0.02, m=mm)
        p.box("BldGlass", (-0.16, -0.09, -0.32), (0.16, -0.05, 0.3), m=mm)
    # corbels and the gallery
    for k in range(18):
        a = 2 * math.pi * k / 18
        p.box("BldStone", (-0.09, 0.0, -0.18), (0.09, 0.32, 0.18), m=M((math.cos(a) * (R1 - 0.05), math.sin(a) * (R1 - 0.05), Z1 + 0.15), (0, 0, a - math.pi / 2)))
    p.cyl("BldStone", R1 + 0.06, 0.12, segs=20, m=M((0, 0, Z1)))
    p.cyl("BldStone", R1 + 0.42, 0.16, segs=24, m=M((0, 0, GAL_Z - 0.16)))
    # the railing: iron posts and a top rail, simple shapes
    rr = R1 + 0.36
    n = 20
    for k in range(n):
        a = 2 * math.pi * k / n
        rod(p, "BldIron", (math.cos(a) * rr, math.sin(a) * rr, GAL_Z), (math.cos(a) * rr, math.sin(a) * rr, GAL_Z + 0.72), 0.018, segs=5)
        b = 2 * math.pi * (k + 1) / n
        for hz in (0.72, 0.36):
            rod(p, "BldIron", (math.cos(a) * rr, math.sin(a) * rr, GAL_Z + hz), (math.cos(b) * rr, math.sin(b) * rr, GAL_Z + hz), 0.016, segs=5)
    # the lamp room: a stone drum, the glazed lantern with iron bars, the dome, a ball, the weathervane
    p.cyl("BldStone", 0.78, 0.55, segs=16, m=M((0, 0, GAL_Z)))
    LZ = GAL_Z + 0.55
    p.cyl("BldLampGlass", 0.68, 0.85, segs=16, m=M((0, 0, LZ)))
    for k in range(8):
        a = 2 * math.pi * k / 8
        rod(p, "BldIron", (math.cos(a) * 0.70, math.sin(a) * 0.70, LZ), (math.cos(a) * 0.70, math.sin(a) * 0.70, LZ + 0.85), 0.025, segs=5)
    p.cyl("BldIron", 0.74, 0.06, segs=16, m=M((0, 0, LZ + 0.42)))
    p.cyl("BldIron", 0.80, 0.07, segs=16, m=M((0, 0, LZ + 0.85)))
    p.lathe("BldDome", [(0.80, 0.0), (0.74, 0.18), (0.6, 0.34), (0.38, 0.46), (0.12, 0.52), (0.0, 0.53)], segs=16,
            m=M((0, 0, LZ + 0.92)), cap_bottom=True)
    p.sphere("BldDome", radius=(0.09, 0.09, 0.09), segs=10, rings=6, m=M((0, 0, LZ + 1.52)))
    VZ = LZ + 1.6
    rod(p, "BldIron", (0, 0, VZ), (0, 0, VZ + 0.6), 0.015, segs=5)
    rod(p, "BldIron", (-0.32, 0, VZ + 0.45), (0.3, 0, VZ + 0.45), 0.012, segs=5)                  # the arrow's shaft
    p.add("BldIron", [(0.3, 0, VZ + 0.39), (0.42, 0, VZ + 0.45), (0.3, 0, VZ + 0.51)], [(0, 1, 2), (2, 1, 0)])   # its head
    p.box("BldIron", (-0.38, -0.005, VZ + 0.39), (-0.26, 0.005, VZ + 0.51))                          # its tail
    return B.finish(p, parent, rng)


PIECES = [
    ("lighthouse", lighthouse_12, dict(
        desc="Placeholder lighthouse (plan Z1): plain tapering tower on a flat stone base, pale plaster over stone, arched door and windows, corbelled iron-railed gallery, glazed lantern, dark dome, plain arrow weathervane. 12 m to the vane, as built. Looks only.",
        pivot="centre of the base at ground level", ground=True, ao_dist=0.9)),
    ("lighthouse_tall", lighthouse_19, dict(
        desc="The same lighthouse after its free upgrade: 19.4 m to the vane, a slimmer top and more windows.",
        pivot="centre of the base at ground level", ground=True, ao_dist=0.9)),
]


def main():
    entries = {}
    for name, fn, info in PIECES:
        B.register_slots()
        C.clear_scene()
        B.register_slots()
        rng = random.Random(sum(map(ord, name)) * 31 + 7)
        root = C.node(name)
        ob = fn(root, rng)
        B.bake(ob, ground=info.get("ground", True), dist=info.get("ao_dist", 0.7), rays=info.get("rays", 32))
        path = os.path.join(B.OUT_DIR, name + ".glb")
        B.export([root], path)
        ent = {
            "file": os.path.relpath(path, C.GODOT).replace(os.sep, "/"),
            "description": info["desc"], "pivot": info["pivot"], "front": "+Z in Godot",
            "size_m": B._size([root]), "tris": C.tri_count([root]), "file_kb": round(os.path.getsize(path) / 1024),
            "materials": C.slots_of([root]),
        }
        ent["node"] = ob.name
        entries[name] = ent
        print(name, "tris", ent["tris"], "kb", ent["file_kb"], ent["size_m"], flush=True)
    used = set()
    for e in entries.values():
        used.update(e["materials"])
    mats = {k: v for k, v in B.MATS.items() if k in used}
    data = {
        "about": "Buildings pack 8 (plan Z1): the placeholder lighthouse (tools/kit/props/buildings8.py). Same conventions: metres, +Y up, "
                 "fronts face +Z, contact shading in the vertex colour, shared outside textures (no new texture files).",
        "textured_slots": sorted(k for k, v in mats.items() if "c" in v),
        "texture_sources": {k: v["src"] for k, v in mats.items()},
        "texture_files": {k: {x: os.path.normpath(os.path.join("kit/props/buildings", v[x])).replace(os.sep, "/")
                              for x in ("c", "n", "r") if x in v} for k, v in mats.items()},
        "material_factors": {k: list(v["factor"]) for k, v in mats.items() if "factor" in v},
        "tile_m": {k: v["tile"] for k, v in mats.items() if "c" in v},
        "paving_height_maps": {},
        "new_textures": [],
        "groups": {GROUP: entries},
    }
    with open(MANIFEST, "w") as f:
        json.dump(data, f, indent=1)
    print("wrote", MANIFEST)


if __name__ == "__main__":
    main()
