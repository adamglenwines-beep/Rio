"""Borgo buildings pack 6 (15 Dec 2026, plan W2): the cistern, a rainwater tank for hill ground no well
reaches. Made the same way as the other small buildings (packs 2 to 5).

  cistern   a low rubble-stone tank, 4.0 x 3.2 m and 1.3 m high, with a flat paved top inside a low kerb
            that catches the rain, a round stone well-head with a timber beam, rope and bucket, stone
            steps up to the top, and an overflow spout over a small stone trough. All on a 4 x 4 m base.

Blender axes: X right, front faces -Y (= +Z in Godot), Z up.

Run:  python3 tools/kit/props/buildings6.py
Writes godot/kit/props/buildings/cistern.glb and godot/data/kit_buildings6.json.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings3 as B3  # noqa: E402,F401  (imports packs 1 and 2 and bpy)
from buildings2 import (B, C, BPart, beam, outline, plinth, quoins, rod, rope,  # noqa: E402
                        wall_poly, wf_back, wf_front, wf_left, wf_right)
from mathutils import Vector  # noqa: E402

GROUP = "buildings6"
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings6.json")


def cistern(parent, rng):
    p = BPart("cistern")
    W, D, TD, H, T = 4.0, 4.0, 3.2, 1.3, 0.45
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    ty0 = y1 - TD                                             # the tank's front wall; the strip in front holds the steps and trough
    plinth(p, x0, x1, y0, y1)
    p.tone = 0.92                                             # the paved strip in front of the tank
    n = 5
    for a in range(n):
        for b in range(2):
            p.tone = 0.86 + rng.uniform(0.0, 0.12)
            p.box("BldStone", (x0 + W * a / n + 0.012, y0 + (ty0 - y0) * b / 2 + 0.012, -0.05),
                  (x0 + W * (a + 1) / n - 0.012, y0 + (ty0 - y0) * (b + 1) / 2 - 0.012, 0.035 + rng.uniform(0, 0.012)), bevel=0.012)
    p.tone = None
    kw = dict(rim=T, reveal=0.3, grid=0.8, skip_sides=True)
    wall_poly(p, "BldRubble", outline(W, H), [], m=wf_front(x0, ty0), **kw)
    wall_poly(p, "BldRubble", outline(TD, H), [], m=wf_right(x1, ty0), **kw)
    wall_poly(p, "BldRubble", outline(W, H), [], m=wf_back(x1, y1), **kw)
    wall_poly(p, "BldRubble", outline(TD, H), [], m=wf_left(x0, y1), **kw)
    for cx, cy, sx, sy in ((x0, ty0, 1, 1), (x1, ty0, -1, 1), (x1, y1, -1, -1), (x0, y1, 1, -1)):
        quoins(p, "BldStone", cx, cy, sx, sy, 0.0, H + 0.02, rng, h=0.33, long=0.52, short=0.3)
    # ---- the paved top: big slabs falling a little to a drain hole, inside a low kerb that holds the rain
    nx, ny = 5, 4
    for a in range(nx):
        for b in range(ny):
            p.tone = 0.9 + rng.uniform(-0.07, 0.08)
            xa, xb = x0 + 0.2 + (W - 0.4) * a / nx, x0 + 0.2 + (W - 0.4) * (a + 1) / nx
            ya, yb = ty0 + 0.2 + (TD - 0.4) * b / ny, ty0 + 0.2 + (TD - 0.4) * (b + 1) / ny
            p.box("BldStone", (xa + 0.01, ya + 0.01, H - 0.12), (xb - 0.01, yb - 0.01, H + rng.uniform(0.0, 0.015)), bevel=0.012)
    p.tone = 0.45
    p.box("BldStoneDark", (x0 + 0.25, ty0 + 0.25, H - 0.2), (x1 - 0.25, y1 - 0.25, H - 0.03))   # dark under the joints
    p.tone = None
    K = 0.24                                                  # kerb: 0.2 m wide, 0.24 m high, a gap at the head of the steps
    ST0, ST1 = x0 + 0.25, x0 + 1.2                            # the steps' width along the front
    for (ax, ay, bx, by) in ((x0 - 0.03, y1 - 0.2, x1 + 0.03, y1 + 0.03), (x0 - 0.03, ty0 - 0.03, x0 + 0.2, y1 + 0.03),
                             (x1 - 0.2, ty0 - 0.03, x1 + 0.03, y1 + 0.03), (ST1, ty0 - 0.03, x1 + 0.03, ty0 + 0.2),
                             (x0 - 0.03, ty0 - 0.03, ST0, ty0 + 0.2)):
        L = max(bx - ax, by - ay)
        m = max(1, round(L / 0.8))
        for k in range(m):
            p.tone = 0.95 + rng.uniform(-0.06, 0.07)
            if bx - ax > by - ay:
                p.box("BldStone", (ax + L * k / m + 0.008, ay, H - 0.02), (ax + L * (k + 1) / m - 0.008, by, H + K + rng.uniform(-0.01, 0.01)), bevel=0.02)
            else:
                p.box("BldStone", (ax, ay + L * k / m + 0.008, H - 0.02), (bx, ay + L * (k + 1) / m - 0.008, H + K + rng.uniform(-0.01, 0.01)), bevel=0.02)
    p.tone = 0.93                                             # the threshold slab at the head of the steps
    p.box("BldStone", (ST0 - 0.01, ty0 - 0.05, H - 0.16), (ST1 + 0.01, ty0 + 0.21, H + 0.012), bevel=0.012)
    p.box("BldStone", (x0 + 0.02, ty0 + 0.02, H - 0.3), (x1 - 0.02, y1 - 0.02, H - 0.04))   # stone under the joints at the edge
    p.box("BldStone", (x0 - 0.045, ty0 - 0.05, H - 0.16), (ST0 + 0.005, ty0 + 0.2, H + 0.0), bevel=0.012)   # the stone the short kerb sits on
    p.tone = None
    # ---- stone steps up the front, on the left
    ns = 4
    for k in range(ns):
        p.tone = 0.9 + rng.uniform(-0.05, 0.07)
        top = H * (k + 1) / (ns + 1)
        run = ty0 - y0 - 0.05                                 # each step is its own column of stone (no faces inside one another)
        p.box("BldStone", (ST0, ty0 - run * (ns - k) / ns, 0.0), (ST1, ty0 - run * (ns - k - 1) / ns + (0.02 if k == ns - 1 else 0.0), top), bevel=0.015)
    p.tone = None
    # ---- the well-head on the top: a round stone ring, two posts and a beam, rope and bucket
    wx, wy = 0.75, ty0 + 1.35
    rod(p, "BldStone", (wx, wy, H), (wx, wy, H + 0.2), 0.62, segs=14)                 # the round step
    rod(p, "BldStone", (wx, wy, H + 0.2), (wx, wy, H + 0.86), 0.47, segs=14)
    rod(p, "BldStone", (wx, wy, H + 0.86), (wx, wy, H + 0.95), 0.53, segs=14)         # the rim
    rod(p, "BldDark", (wx, wy, H + 0.951), (wx, wy, H + 0.957), 0.36, segs=14)        # the dark mouth
    for sg in (-1, 1):
        beam(p, "BldTimberDark", (wx + sg * 0.62, wy, H + 0.02), (wx + sg * 0.62, wy, H + 2.15), 0.11)
        beam(p, "BldTimber", (wx + sg * 0.62, wy, H + 1.75), (wx + sg * 0.3, wy, H + 2.1), 0.07, bevel=0.005)
    beam(p, "BldTimberDark", (wx - 0.8, wy, H + 2.15), (wx + 0.8, wy, H + 2.15), 0.13)
    rod(p, "BldIron", (wx, wy - 0.04, H + 1.95), (wx, wy + 0.04, H + 1.95), 0.1, segs=10)   # the pulley wheel
    rod(p, "BldIron", (wx, wy, H + 1.95), (wx, wy, H + 2.1), 0.012, segs=5)
    rope(p, [(wx - 0.1, wy, H + 1.95), (wx - 0.1, wy, H + 0.96)])
    bx, by = wx + 0.1, wy - 0.33                                # the bucket stands on the rim, the rope tied to its handle
    rope(p, [(wx + 0.1, wy, H + 1.95), (wx + 0.1, wy - 0.1, H + 1.5), (bx, by, H + 1.26)])
    rod(p, "BldTimber", (bx, by, H + 0.95), (bx, by, H + 1.2), 0.11, segs=9, r2=0.135)
    rod(p, "BldIron", (bx, by, H + 1.0), (bx, by, H + 1.02), 0.118, segs=9)
    rod(p, "BldIron", (bx, by, H + 1.14), (bx, by, H + 1.16), 0.133, segs=9)
    rod(p, "BldDark", (bx, by, H + 1.2), (bx, by, H + 1.203), 0.115, segs=9)
    rope(p, [(bx - 0.13, by, H + 1.19), (bx - 0.07, by, H + 1.25), (bx, by, H + 1.27), (bx + 0.07, by, H + 1.25), (bx + 0.13, by, H + 1.19)], r=0.009)
    # ---- the drain hole in the paving where the rain goes down, and its iron grate
    gx, gy = -1.0, ty0 + 1.9
    rod(p, "BldDark", (gx, gy, H + 0.012), (gx, gy, H + 0.02), 0.17, segs=10)
    for k in range(-2, 3):
        p.box("BldIron", (gx + k * 0.07 - 0.012, gy - 0.16, H + 0.02), (gx + k * 0.07 + 0.012, gy + 0.16, H + 0.035))
    # ---- the overflow: a stone spout through the front wall on the right, over a small stone trough
    sx = 1.25
    p.box("BldStone", (sx - 0.11, ty0 - 0.42, H - 0.42), (sx + 0.11, ty0 + 0.05, H - 0.27), bevel=0.02)
    p.box("BldDark", (sx - 0.05, ty0 - 0.425, H - 0.3), (sx + 0.05, ty0 - 0.1, H - 0.268))
    tx0, tx1, tya, tyb = sx - 0.55, sx + 0.55, ty0 - 0.72, ty0 - 0.06
    p.box("BldStone", (tx0, tya, 0.03), (tx1, tyb, 0.5), bevel=0.03)
    p.box("BldDark", (tx0 + 0.1, tya + 0.1, 0.42), (tx1 - 0.1, tyb - 0.1, 0.503))
    p.tone = 0.55                                             # the damp streak under the spout
    p.box("BldStoneDark", (sx - 0.09, ty0 - 0.012, 0.5), (sx + 0.09, ty0 + 0.0, H - 0.42))
    p.tone = None
    # ---- a rain pipe at the back corner, as from a neighbour's eave: terracotta, into the tank's top
    px_, py_ = x1 - 0.45, y1 - 0.45
    rod(p, "BldCoppo", (px_, py_, H), (px_, py_, H + 0.3), 0.14, segs=9)
    rod(p, "BldCoppo", (px_, py_, H + 0.3), (px_, py_, H + 0.52), 0.14, segs=9, r2=0.22)
    rod(p, "BldDark", (px_, py_, H + 0.521), (px_, py_, H + 0.525), 0.19, segs=9)
    return B.finish(p, parent, rng)


PIECES = [
    ("cistern", cistern, dict(
        desc="Cistern: a low rubble-stone rainwater tank, 4.0 x 3.2 m and 1.3 m high, with dressed corner stones, a flat "
             "top paved with big stone slabs inside a low stone kerb that holds the rain, an iron grate over the drain "
             "hole, a round stone well-head with two timber posts, a beam, a pulley, a rope and a wooden bucket on its "
             "rim, four stone steps up the front on the left, an overflow spout over a small stone trough on the right, "
             "and a terracotta rain funnel at the back corner. The strip in front of the tank is paved.",
        pivot="centre of the 4 x 4 m base at ground level: x = -2 to 2, z = -2 to 2 (Godot); the tank stands at the back",
        ground=True, ao_dist=0.6,
        plinth="plain stone base from y = -1.2 to 0 under the whole 4 x 4 m block; on a slope the game adds its own "
               "rubble base below that",
        notes="Fronts face +Z: the steps, the spout and the trough are at the front. The well-head's beam is 3.5 m up.")),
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
        "about": "Buildings pack 6 (plan W2): the cistern (tools/kit/props/buildings6.py). "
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
