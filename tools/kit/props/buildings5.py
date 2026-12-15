"""Borgo buildings pack 5 (14 Dec 2026, plan M1): the small mule stable, made the same way as pack 3's
mule stable (buildings3.py) and of the same family, for steep ground: about half the big one's footprint.

  small_mule_stable   two storeys on a 3.9 x 4.3 m stone block: one open stall under a timber lintel,
                      a small hay loft over it with a hoist, tiled roof. No lean-to.

Blender axes: X right, front faces -Y (= +Z in Godot), Z up.

Run:  python3 tools/kit/props/buildings5.py
Writes godot/kit/props/buildings/small_mule_stable.glb and godot/data/kit_buildings5.json.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings3 as B3  # noqa: E402  (imports packs 1 and 2, bpy, and registers the hay and leather colours)
from buildings2 import (B, C, M, PI, BPart, bars, beam, coppo_slope2, door_leaf, ext, frame,  # noqa: E402
                        leaf_m, outline, plinth, quad, quoins, ragged, rect, ridge_tiles, rod,
                        room, rope, sag, wall_poly, wf_back, wf_front, wf_left, wf_right, window)
from buildings3 import hay_bale, loose_hay  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

GROUP = "buildings5"
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings5.json")


def small_mule_stable(parent, rng):
    p = BPart("small_mule_stable")
    W, D, H, F1, RISE, T = 3.9, 4.3, 4.4, 2.45, 1.0, 0.45
    x0, x1, y0, y1 = -W / 2, W / 2, -D / 2, D / 2
    plinth(p, x0, x1, y0, y1)
    mf, mr, mb, ml = wf_front(x0, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    mo = Matrix.Translation((0, -0.02, 0))
    kw = dict(rim=T, reveal=0.3, grid=0.9, skip_sides=True)
    pk = dict(rim=0.02, reveal=0.02, grid=0.9, skip_bottom=False)

    def hole(wn):
        return rect(wn[0] - wn[1] / 2, wn[0] + wn[1] / 2, wn[2], wn[3])
    # ---- front: one open stall under a timber lintel, a stone pier with a small barred window on the right,
    #      the hay loft above with its door over the stall
    SX0, SX1, SH = 0.5, 2.7, 2.15
    LOFT = (1.6, 1.0, 2.85, 4.05)
    GWIN = (3.3, 0.45, 1.15, 1.7)
    fo = [(0.0, 0.0), (SX0, 0.0), (SX0, SH), (SX1, SH), (SX1, 0.0), (W, 0.0), (W, H), (0.0, H)]
    wall_poly(p, "BldRubble", fo, [hole(LOFT), hole(GWIN)], m=mf, **kw)
    pl = [(0.0, F1 + 0.3), (SX0 + 0.2, F1 + 0.0), (SX1, F1 + 0.08), (W, F1 + 0.35), (W, H), (0.0, H)]
    wall_poly(p, "BldPlasterOchre", ragged(ext(pl, W), rng, [1, 1, 1, 0, 0, 0]), [hole(LOFT)], m=mf @ mo, **pk)
    p.tone = 0.95                                             # a bare patch where the plaster has fallen
    cx, cz, rx, rz = 3.3, 3.7, 0.32, 0.26
    quad(p, "BldRubble", [(cx - rx, -0.025, cz - rz), (cx + rx, -0.025, cz - rz), (cx + rx, -0.025, cz + rz), (cx - rx, -0.025, cz + rz)], (0, -1, 0), mf)
    p.tone = None
    # ---- right gable: one shuttered window in the loft, a vent below
    RU, RV = (2.15, 0.65, 3.0, 3.8), (1.4, 0.35, 1.25, 1.7)
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), [hole(RU), hole(RV)], m=mr, **kw)
    wall_poly(p, "BldPlasterOchre", ragged(ext([(0.0, 2.8), (1.6, 2.55), (D, 2.9), (D, H), (D / 2, H + RISE), (0, H)], D), rng, [1, 1, 1, 0, 0, 0]),
              [hole(RU)], m=mr @ mo, **pk)
    # ---- back: plain stone below, plaster above
    wall_poly(p, "BldRubble", outline(W, H), [], m=mb, **kw)
    wall_poly(p, "BldPlasterOchre", ragged(ext([(0.0, 2.95), (1.7, 2.6), (W, 2.85), (W, H), (0, H)], W), rng, [1, 1, 1, 0, 0]), [], m=mb @ mo, **pk)
    # ---- left gable: bare stone, a vent
    LV = (2.9, 0.35, 1.25, 1.7)
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), [hole(LV)], m=ml, **kw)
    for cx, cy, sx, sy in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x1, y1, -1, -1), (x0, y1, 1, -1)):
        quoins(p, "BldStone", cx, cy, sx, sy, 0.0, H - 0.1, rng, h=0.46, long=0.58, short=0.32)
    # ---- the stall: heavy lintel, joist ends, a low gate swung open, manger, hay rack, hay
    p.tone = 0.9
    p.box("BldTimberDark", (SX0 - 0.3, -0.12, SH), (SX1 + 0.3, 0.3, SH + 0.3), bevel=0.02, m=mf)
    for k in range(6):
        xx = SX0 + 0.15 + (SX1 - SX0 - 0.3) * k / 5
        p.box("BldTimberDark", (xx - 0.07, -0.2, SH + 0.32), (xx + 0.07, 0.0, SH + 0.46), bevel=0.01, m=mf)
    p.tone = None
    for sgn, px in ((1, SX0), (-1, SX1)):                     # knee braces from the jambs to the lintel
        p.tone = 0.95
        beam(p, "BldTimber", mf @ Vector((px + sgn * 0.02, 0.0, SH - 0.6)), mf @ Vector((px + sgn * 0.55, 0.0, SH - 0.02)), 0.09, bevel=0.006)
        p.tone = None
    room(p, mf, (SX0, T - 0.01, 0.06), (SX1, D - 0.35, SH), "BldRubble", tone=0.42)
    p.tone = 0.6
    p.box("BldTimberDark", (SX0 + 0.15, D - 0.85, 0.55), (SX1 - 0.15, D - 0.4, 0.85), bevel=0.01, m=mf)
    for j in range(9):
        xx = SX0 + 0.2 + (SX1 - SX0 - 0.4) * j / 8
        rod(p, "BldTimberDark", mf @ Vector((xx, D - 0.75, 1.05)), mf @ Vector((xx, D - 0.42, 1.75)), 0.018, segs=5)
    p.tone = None
    loose_hay(p, mf, rng, SX0 + 0.1, SX1 - 0.1, T + 0.1, D - 0.4, 0.07, n=22, h=0.14)
    loose_hay(p, mf, rng, SX0 + 0.25, SX1 - 0.25, D - 0.82, D - 0.45, 0.85, n=9, h=0.16)
    door_leaf(p, leaf_m(mf, SX0 + 0.08, 0.05, 28, 1), 1.05, 1, 0.12, lambda lx: 1.25, rng, brace=True)
    hay_bale(p, mf @ M((SX1 - 0.75, 1.1, 0.07), (0, 0, 8)), rng)
    # ---- the hay loft: door with one leaf open, bales inside, a hoist beam with a pulley and rope
    LX, LW, LZ0, LZ1 = LOFT[0], LOFT[1], LOFT[2], LOFT[3]
    p.tone = 0.9
    for xx in (LX - LW / 2 - 0.08, LX + LW / 2 + 0.08):
        p.box("BldTimberDark", (xx - 0.07, -0.06, LZ0 - 0.06), (xx + 0.07, 0.12, LZ1 + 0.06), m=mf)
    p.box("BldTimberDark", (LX - LW / 2 - 0.22, -0.08, LZ1), (LX + LW / 2 + 0.22, 0.14, LZ1 + 0.16), bevel=0.01, m=mf)
    p.box("BldTimberDark", (LX - LW / 2 - 0.15, -0.16, LZ0 - 0.1), (LX + LW / 2 + 0.15, 0.14, LZ0), bevel=0.01, m=mf)
    p.tone = None
    room(p, mf, (LX - LW / 2, T - 0.01, LZ0), (LX + LW / 2, T + 1.4, LZ1), "BldTimberDark", tone=0.4)
    hay_bale(p, mf @ M((LX - 0.1, T + 0.55, LZ0), (0, 0, 4)), rng, s=(0.85, 0.46, 0.38))
    hay_bale(p, mf @ M((LX + 0.08, T + 0.6, LZ0 + 0.38), (0, 0, -6)), rng, s=(0.85, 0.46, 0.38))
    loose_hay(p, mf, rng, LX - LW / 2 + 0.05, LX + LW / 2 - 0.05, -0.12, T, LZ0, n=8, h=0.12)
    door_leaf(p, leaf_m(mf, LX + LW / 2 - 0.01, 0.02, 165, -1), LW - 0.02, -1, LZ0 + 0.02, lambda lx: LZ1 - 0.02, rng, brace=True)
    HB = LZ1 + 0.3
    p.tone = 0.9
    beam(p, "BldTimberDark", mf @ Vector((LX, T, HB)), mf @ Vector((LX, -0.8, HB)), 0.14, 0.18, bevel=0.012)
    beam(p, "BldTimberDark", mf @ Vector((LX, -0.02, HB - 0.6)), mf @ Vector((LX, -0.5, HB - 0.06)), 0.08, bevel=0.008)
    p.tone = None
    PY = -0.66
    p.box("BldTimberDark", (LX - 0.035, PY - 0.07, HB - 0.36), (LX + 0.035, PY + 0.07, HB - 0.09), bevel=0.01, m=mf)
    p.cyl("BldIron", 0.06, 0.08, segs=10, m=mf @ M((LX - 0.04, PY, HB - 0.25), (0, 90, 0)))
    HZ = 1.6
    rope(p, [mf @ Vector((LX, PY - 0.055, HB - 0.25)), mf @ Vector((LX, PY - 0.055, HZ + 0.2))])
    hook = [(LX, PY - 0.055, HZ + 0.2), (LX, PY - 0.055, HZ + 0.06), (LX, PY - 0.02, HZ - 0.02), (LX, PY - 0.06, HZ - 0.075),
            (LX, PY - 0.115, HZ - 0.04), (LX, PY - 0.12, HZ + 0.01)]
    p.sweep("BldIron", [mf @ Vector(q) for q in hook], radius=0.013, segs=5)
    cl = mf @ Vector((SX1 + 0.28, -0.06, 1.0))                # the rope tied off on a cleat on the pier
    rope(p, sag(mf @ Vector((LX, PY + 0.055, HB - 0.25)), cl, 0.3, 9))
    p.box("BldIron", (SX1 + 0.26, -0.09, 0.9), (SX1 + 0.3, 0.02, 1.1), m=mf)
    # ---- windows and vents
    window(p, mr, *RU, rng, mode="ajar", glass=False)
    p.box("BldDark", (RU[0] - RU[1] / 2 - 0.02, 0.24, RU[2]), (RU[0] + RU[1] / 2 + 0.02, 0.26, RU[3]), m=mr)
    xa, xb = GWIN[0] - GWIN[1] / 2, GWIN[0] + GWIN[1] / 2
    p.box("BldDark", (xa - 0.02, 0.24, GWIN[2]), (xb + 0.02, 0.26, GWIN[3]), m=mf)
    bars(p, mf, GWIN[0], GWIN[2], GWIN[1], GWIN[3] - GWIN[2], y=0.1, nv=2, nh=1)
    p.box("BldStone", (xa - 0.1, -0.07, GWIN[2] - 0.09), (xb + 0.1, 0.14, GWIN[2]), bevel=0.012, m=mf)
    p.box("BldTimberDark", (xa - 0.14, -0.04, GWIN[3]), (xb + 0.14, 0.12, GWIN[3] + 0.14), m=mf)
    for mm, vn in ((mr, RV), (ml, LV)):
        xa, xb = vn[0] - vn[1] / 2, vn[0] + vn[1] / 2
        p.box("BldDark", (xa, 0.24, vn[2]), (xb, 0.26, vn[3]), m=mm)
        bars(p, mm, vn[0], vn[2], vn[1], vn[3] - vn[2], y=0.1, nv=2, nh=0)
    # a lantern, a rope coil and a horseshoe on the pier; a stone trough against it
    p.box("BldIron", (SX1 + 0.45, -0.3, 2.45), (SX1 + 0.49, 0.0, 2.49), m=mf)
    p.box("BldIron", (SX1 + 0.4, -0.36, 2.18), (SX1 + 0.54, -0.24, 2.4), m=mf)
    p.box("BldGlass", (SX1 + 0.42, -0.34, 2.21), (SX1 + 0.52, -0.26, 2.37), m=mf)
    coil = [(SX1 + 0.95 + 0.12 * math.sin(2 * PI * k / 10), -0.1 - 0.012 * (k // 10), 2.05 + 0.15 * math.cos(2 * PI * k / 10)) for k in range(21)]
    rope(p, [mf @ Vector(q) for q in coil], r=0.013, segs=4)
    p.sweep("BldIron", [mf @ Vector((SX1 + 0.5 + 0.07 * math.cos(a), -0.05, 1.95 + 0.08 * math.sin(a))) for a in [PI * (-0.2 + 1.4 * k / 9) for k in range(10)]],
            radius=0.01, segs=4)
    p.tone = 0.95
    p.box("BldStone", (SX1 + 0.22, -0.5, 0.0), (W - 0.12, -0.04, 0.5), bevel=0.03, m=mf)
    p.tone = 0.6
    p.box("BldGlass", (SX1 + 0.3, -0.43, 0.38), (W - 0.2, -0.11, 0.46), m=mf)
    p.tone = None
    p.box("BldStone", (SX0 - 0.1, -0.4, -0.3), (SX1 + 0.1, 0.0, 0.06), bevel=0.02, m=mf)   # sill of setts along the stall
    # ---- roof: ridge along X, coppi, rafter ends
    zr = H + RISE
    pitch = math.atan2(RISE, D / 2)
    for s in (-1, 1):
        mt, width = frame((x0 - 0.33, 0, zr), (x1 + 0.33, 0, zr), (0, s), pitch)
        run = (D / 2 + 0.42) / math.cos(pitch)
        coppo_slope2(p, mt, width, run, rng, px=0.26, cl=0.44)
        k = 0.3
        while k < width - 0.2:
            p.tone = 1.0 + rng.uniform(-0.1, 0.06)
            p.box("BldTimber", (k - 0.045, run - 0.85, -0.2), (k + 0.045, run - 0.04, -0.075), m=mt)
            k += 0.6
        p.tone = None
    ridge_tiles(p, (x0 - 0.35, 0, zr + 0.06), (x1 + 0.35, 0, zr + 0.06), rng)
    return B.finish(p, parent, rng)


PIECES = [
    ("small_mule_stable", small_mule_stable, dict(
        desc="Small mule stable for steep ground, of the same family as pack 3's mule stable and about half its footprint: a "
             "two-storey Ligurian building on a 3.9 x 4.3 m stone block, rubble stone below with one open stall under a heavy "
             "timber lintel (knee braces, a low plank gate swung open, manger, hay rack and hay inside), ochre plaster with a "
             "fallen patch on the small hay loft above, a loft door with one leaf open and bales inside, a short hoist beam "
             "with a pulley, rope and hook, a barred window and a stone trough at the pier, a lantern, one shuttered window in the gable, terracotta tile roof. No lean-to, no chimney.",
        pivot="centre of the stone block at ground level: x = -1.95 to 1.95, z = -2.15 to 2.15 (Godot)",
        ground=True, ao_dist=0.8,
        plinth="plain stone base from y = -1.2 to 0 under the whole 3.9 x 4.3 m block; on a slope the game adds its own "
               "rubble base below that",
        notes="Fronts face +Z. The trough and the setts reach 0.5 m in front of the wall; the hoist beam sticks out 0.8 m at "
              "about 4.3 m up. No mule is modelled (the game draws no animals yet).")),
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
        "about": "Buildings pack 5 (plan M1): the small mule stable, made like pack 3's (tools/kit/props/buildings5.py). "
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
