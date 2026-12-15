"""Borgo buildings pack 7 (15 Dec 2026, plan F4): anchovies and night fishing. Made the same way as packs 2 to 6.

  display_anchovies  a market-table display: two shallow wooden trays, the left with rows of small silver
                     anchovies laid head to tail on a bed of coarse salt, the right heaped with fresh anchovies,
                     a lemon and a sprig of green. Sits on the market stall's table, like display_shellfish.
  lampara            the lamp of an anchovy boat: a stout pole with an iron bracket and a brass lantern with a
                     glass chimney under a little reflector hood. The game lights the glass at night.

Blender axes: X right, front faces -Y (= +Z in Godot), Z up.

Run:  python3 tools/kit/props/buildings7.py
Writes godot/kit/props/buildings/display_anchovies.glb, lampara.glb and godot/data/kit_buildings7.json.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings3 as B3  # noqa: E402,F401  (imports packs 1 and 2 and bpy)
from buildings2 import B, C, BPart, rod, tray  # noqa: E402
from common import M  # noqa: E402

GROUP = "buildings7"
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings7.json")

B.MATS.update({
    "BldAnchovy": dict(factor=(0.55, 0.6, 0.66), rough=0.25, metal=0.25, tile=1.0, src="flat colour (silver anchovy flank)"),
    "BldAnchovyBack": dict(factor=(0.1, 0.16, 0.24), rough=0.3, tile=1.0, src="flat colour (blue-black anchovy back)"),
    "BldSalt": dict(factor=(0.88, 0.86, 0.8), rough=0.85, tile=1.0, src="flat colour (coarse salt)"),
    "BldBrass": dict(factor=(0.62, 0.45, 0.16), rough=0.35, metal=0.8, tile=1.0, src="flat colour (brass)"),
    "BldLampGlass": dict(factor=(0.95, 0.85, 0.55), rough=0.1, tile=1.0, src="flat colour (lamp glass; the game makes it glow at night)"),
    "BldGreen": dict(factor=(0.1, 0.28, 0.06), rough=0.6, tile=1.0, src="flat colour (parsley)", double=True),
})


def anchovy(p, loc, rz, rng, s=1.0, bend=0.0):
    L, Wd, Ht = 0.06 * s, 0.0075 * s, 0.009 * s
    m = M(loc, (0, 0, rz))
    def deform(d):
        return 1.0
    p.tone = rng.uniform(0.85, 1.15)
    p.sphere("BldAnchovy", (L, Wd, Ht), segs=6, rings=3, m=m)
    p.tone = rng.uniform(0.8, 1.1)
    p.sphere("BldAnchovyBack", (L * 0.9, Wd * 0.55, Ht * 0.45), segs=4, rings=2, m=m @ M((0, 0, Ht * 0.62)))
    p.tone = None
    # the forked tail
    for side in (-1, 1):
        p.box("BldAnchovyBack", (-0.016 * s, -0.0012, -0.001), (0.004, 0.0012, 0.006 * s),
              m=m @ M((-L * 0.92, 0, 0), (0, 0, side * 18)))


def display_anchovies(parent, rng):
    p = BPart("display_anchovies")
    TW, TD = 0.455, 0.68
    cxs = (-0.24, 0.24)
    for cx in cxs:
        p.box("BldDark", (cx - TW / 2 + 0.012, -TD / 2 + 0.012, 0.012), (cx + TW / 2 - 0.012, TD / 2 - 0.012, 0.018))
    for cx in cxs:
        tray(p, cx, TW, TD, rng)
    # ---- left: a bed of coarse salt, rows of anchovies head to tail
    hw, hd = TW / 2 - 0.018, TD / 2 - 0.018
    p.tone = 0.95
    p.grid("BldSalt", [[(cxs[0] + (2 * i / 6 - 1) * hw, (2 * j / 8 - 1) * hd, 0.026 + 0.004 * math.sin(i * 1.9 + j * 2.7))
                        for j in range(9)] for i in range(7)], smooth=True)
    p.tone = None
    rows = 7
    for r in range(rows):
        y = -hd + 0.04 + (2 * hd - 0.08) * r / (rows - 1)
        n = 3
        for k in range(n):
            x = cxs[0] - hw + 0.075 + (2 * hw - 0.15) * k / (n - 1) + rng.uniform(-0.006, 0.006)
            anchovy(p, (x, y + rng.uniform(-0.004, 0.004), 0.036), 180 * (r % 2) + rng.uniform(-6, 6), rng)
    for i in range(40):                                      # salt crystals on top
        p.tone = rng.uniform(0.9, 1.05)
        q = (cxs[0] + rng.uniform(-hw, hw), rng.uniform(-hd, hd), 0.03 + rng.uniform(0.0, 0.01))
        p.box("BldSalt", (q[0] - 0.003, q[1] - 0.003, q[2]), (q[0] + 0.003, q[1] + 0.003, q[2] + 0.005))
    p.tone = None
    # ---- right: a heap of fresh anchovies, highest in the middle
    def hh(u, v):
        return 0.02 + 0.06 * (max(1 - u * u, 0.0) ** 0.8) * (max(1 - v * v, 0.0) ** 0.8)
    hw2, hd2 = TW / 2 - 0.022, TD / 2 - 0.022
    p.tone = 0.35
    p.grid("BldAnchovyBack", [[(cxs[1] + (2 * i / 6 - 1) * hw2, (2 * j / 8 - 1) * hd2, hh(2 * i / 6 - 1, 2 * j / 8 - 1) - 0.008)
                           for j in range(9)] for i in range(7)], smooth=True)
    p.tone = None
    for i in range(55):
        u, v = rng.uniform(-0.9, 0.9), rng.uniform(-0.92, 0.92)
        anchovy(p, (cxs[1] + u * hw2, v * hd2, hh(u, v) + 0.004), rng.uniform(0, 360), rng, s=rng.uniform(0.85, 1.1))
    p.tone = 1.0
    p.sphere("BldLemon", (0.04, 0.03, 0.03), segs=7, rings=5, m=M((cxs[1] - 0.12, -0.24, 0.09), (0, 0, 30)))
    for k in range(5):                                       # a sprig of parsley
        a = k * 1.3
        p.sphere("BldGreen", (0.018, 0.012, 0.006), segs=6, rings=3, m=M((cxs[1] + 0.13 + 0.02 * math.cos(a), 0.22 + 0.02 * math.sin(a), 0.085), (0, 0, k * 70)))
    p.tone = None
    return B.finish(p, parent, rng)


def lampara(parent, rng):
    p = BPart("lampara")
    H = 1.25
    p.tone = 0.9
    rod(p, "BldTimber", (0, 0, 0), (0, 0, H), 0.035, segs=8)                         # the pole
    p.box("BldTimber", (-0.07, -0.07, 0.0), (0.07, 0.07, 0.06))                       # its foot
    rod(p, "BldIron", (0, 0, H - 0.05), (0.18, 0, H + 0.02), 0.012, segs=6)           # the bracket
    rod(p, "BldIron", (0.18, 0, H + 0.02), (0.18, 0, H - 0.04), 0.008, segs=5)
    p.tone = None
    lx, lz = 0.18, H - 0.3
    p.cyl("BldBrass", 0.06, 0.04, segs=12, m=M((lx, 0, lz)))                          # the lamp's foot, the fount
    p.cyl("BldLampGlass", 0.045, 0.14, segs=12, m=M((lx, 0, lz + 0.04)), r2=0.035)  # the glass chimney
    p.cyl("BldBrass", 0.05, 0.02, segs=12, m=M((lx, 0, lz + 0.18)))                   # its cap
    p.cyl("BldBrass", 0.11, 0.06, segs=14, m=M((lx, 0, lz + 0.2)), r2=0.02)           # the reflector hood
    rod(p, "BldIron", (lx, 0, lz + 0.26), (lx, 0, H - 0.04), 0.006, segs=5)          # hung from the bracket
    return B.finish(p, parent, rng)


def awning(parent, rng):
    """A shop awning for over an osteria's door: striped canvas sloping down and out from the wall on two iron
    arms, with a scalloped valance. Its back edge is on the wall at y = 0 (Blender), front faces -Y."""
    p = BPart("awning")
    W, OUT, TOP, DROP = 2.6, 1.3, 2.75, 0.45
    n = 8
    for i in range(n):                                          # the canvas, in stripes
        xa, xb = -W / 2 + W * i / n, -W / 2 + W * (i + 1) / n
        mat = "BldStripeRed" if i % 2 == 0 else "BldLinen"
        p.grid(mat, [[(xa, 0.0, TOP), (xa, -OUT * 0.5, TOP - DROP * 0.45), (xa, -OUT, TOP - DROP)],
                     [(xb, 0.0, TOP), (xb, -OUT * 0.5, TOP - DROP * 0.45), (xb, -OUT, TOP - DROP)]], smooth=True)
        for k in range(2):                                      # the valance: two scallops a stripe
            xs = xa + (xb - xa) * k / 2
            xe = xa + (xb - xa) * (k + 1) / 2
            xm = (xs + xe) / 2
            p.grid(mat, [[(xs, -OUT, TOP - DROP), (xs, -OUT, TOP - DROP - 0.16)],
                         [(xm, -OUT, TOP - DROP), (xm, -OUT, TOP - DROP - 0.23)],
                         [(xe, -OUT, TOP - DROP), (xe, -OUT, TOP - DROP - 0.16)]], smooth=False)
    p.tone = 0.8
    rod(p, "BldIron", (-W / 2, 0, TOP + 0.02), (W / 2, 0, TOP + 0.02), 0.025, segs=6)          # the roller on the wall
    rod(p, "BldIron", (-W / 2 + 0.05, -OUT, TOP - DROP), (W / 2 - 0.05, -OUT, TOP - DROP), 0.018, segs=6)   # the front bar
    for x in (-W / 2 + 0.06, W / 2 - 0.06):                     # the arms, from low on the wall up to the front bar
        rod(p, "BldIron", (x, 0, TOP - 0.85), (x, -OUT, TOP - DROP), 0.014, segs=5)
        p.box("BldIron", (x - 0.04, -0.02, TOP - 0.92), (x + 0.04, 0.0, TOP - 0.78))
    p.tone = None
    return B.finish(p, parent, rng)


PIECES = [
    ("display_anchovies", display_anchovies, dict(
        desc="Market-table display of anchovies: two shallow wooden trays side by side, the left with rows of small "
             "silver anchovies laid head to tail on coarse salt, the right heaped with fresh anchovies, a lemon and a "
             "sprig of parsley.",
        pivot="centre of the two trays, on the table top (y = 0 is the tray bottom)", ground=False, ao_dist=0.08)),
    ("awning", awning, dict(
        desc="A shop awning for over a door: striped red and linen canvas sloping 1.3 m out from the wall on two iron "
             "arms, a scalloped valance and an iron roller; its top is 2.75 m up, 2.6 m wide.",
        pivot="the middle of its back edge, on the wall, at ground level (y = 0); it reaches out along +Z",
        ground=False, ao_dist=0.3)),
    ("lampara", lampara, dict(
        desc="The lamp of an anchovy boat (lampara): a 1.25 m timber pole with an iron bracket, a brass lamp with a "
             "glass chimney under a reflector hood hanging from it. The glass slot BldLampGlass is lit by the game at night.",
        pivot="foot of the pole, on the deck (y = 0)", ground=False, ao_dist=0.15,
        notes="The glass is about 0.18 m out from the pole and 1.0 m above the deck; the game puts its light there.")),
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
        for k in ("notes", "plinth"):
            if k in info:
                ent[k] = info[k]
        ent["node"] = ob.name
        entries[name] = ent
        print(name, "tris", ent["tris"], "kb", ent["file_kb"], ent["size_m"], flush=True)
    used = set()
    for e in entries.values():
        used.update(e["materials"])
    mats = {k: v for k, v in B.MATS.items() if k in used}
    data = {
        "about": "Buildings pack 7 (plan F4): the anchovy display and the lampara (tools/kit/props/buildings7.py). "
                 "Same conventions: metres, +Y up, fronts face +Z, contact shading in the vertex colour, shared outside "
                 "textures (no new texture files).",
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
        f.write("\n")


if __name__ == "__main__":
    main()
