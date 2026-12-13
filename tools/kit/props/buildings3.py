"""Borgo buildings pack 3 (13 Dec 2026): the mule stable, made the same way as packs 1 and 2
(buildings.py, buildings2.py; see BUILDINGS.md and BUILDINGS2.md), from Adam's reference picture
(a Ligurian stone stable with a hay loft, open stalls under a timber lintel and a tiled lean-to),
cut down to his marked footprint: the building and its lean-to only, no fenced yard in front.

  mule_stable   two storeys: stone stalls below, plastered hay loft above with a hoist; lean-to on -X

Blender axes: X right, front faces -Y (= +Z in Godot), Z up.

Run:  python3 tools/kit/props/buildings3.py
Writes godot/kit/props/buildings/mule_stable.glb and godot/data/kit_buildings3.json.
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings2 as B2  # noqa: E402  (imports buildings, bpy and registers pack 2's materials)
from buildings2 import (B, C, M, PI, BPart, bars, barrel, beam, blocks, coppo_slope2, door_leaf, ext, frame,  # noqa: E402
                        leaf_m, lash, outline, plinth, pole, prism, quad, quoins, ragged, rect, ridge_tiles, rod,
                        room, rope, sack, sag, wall_poly, wf_back, wf_front, wf_left, wf_right, window)
from mathutils import Matrix, Vector  # noqa: E402

GROUP = "buildings3"
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings3.json")

B.MATS.update({
    "BldHay": dict(factor=(0.62, 0.50, 0.26), rough=0.95, tile=1.0, src="flat colour (loose hay and straw)", double=True),
    "BldLinen": dict(B.MATS["BldCloth"], factor=(0.86, 0.80, 0.66)),
    "BldStripeRed": dict(B.MATS["BldCloth"], factor=(0.55, 0.06, 0.05)),
    "BldLeather": dict(factor=(0.26, 0.13, 0.06), rough=0.55, tile=1.0, src="flat colour (saddle leather)"),
})


def hay_bale(p, m, rng, s=(0.9, 0.48, 0.4)):
    """A tied bale: straw-coloured block with two cords round it and loose wisps."""
    sx, sy, sz = s
    p.tone = 1.0 + rng.uniform(-0.08, 0.06)
    p.box("BldWicker", (-sx / 2, -sy / 2, 0), (sx / 2, sy / 2, sz), bevel=0.04, m=m)
    p.tone = 0.75
    for x in (-sx * 0.25, sx * 0.25):
        p.box("BldRope", (x - 0.012, -sy / 2 - 0.006, -0.004), (x + 0.012, sy / 2 + 0.006, sz + 0.006), m=m)
    p.tone = None


def loose_hay(p, m, rng, x0, x1, y0, y1, z, n=26, h=0.18):
    """A low heap of loose hay: tufts as small leaning blades."""
    for _ in range(n):
        cx, cy = rng.uniform(x0, x1), rng.uniform(y0, y1)
        a = rng.uniform(0, PI)
        r = rng.uniform(0.12, 0.26)
        hh = h * rng.uniform(0.5, 1.2)
        p.tone = 1.0 + rng.uniform(-0.15, 0.1)
        quad(p, "BldHay", [(cx - r * math.cos(a), cy - r * math.sin(a), z), (cx + r * math.cos(a), cy + r * math.sin(a), z),
                           (cx + 0.05, cy + 0.03, z + hh)], (math.sin(a), -math.cos(a), 0.4), m)
    p.tone = None


def saddle(p, m, rng):
    """A pack saddle (basto) resting on a rail: a padded arch with two timber bows."""
    p.tone = 1.0 + rng.uniform(-0.1, 0.05)
    pts = [(0.28 * math.cos(a), 0.0, 0.2 * math.sin(a)) for a in [PI * k / 8 for k in range(9)]]
    for y in (-0.16, 0.16):
        p.sweep("BldTimberDark", [(x, y, z) for x, _, z in pts], radius=0.025, segs=5, m=m)
    for x0, x1 in ((-0.3, -0.04), (0.04, 0.3)):
        p.box("BldLeather", (x0, -0.2, -0.02), (x1, 0.2, 0.06), bevel=0.02, m=m @ M((0, 0, 0.12), (0, 18 if x0 < 0 else -18, 0)))
    p.tone = None


def mule_stable(parent, rng):
    p = BPart("mule_stable")
    W, D, H, F1, RISE, T = 6.0, 4.2, 5.0, 2.6, 1.15, 0.45
    x0, x1, y0, y1 = -1.7, 4.3, -2.1, 2.1                   # the stone block; the lean-to runs x -4.3 .. -1.7
    plinth(p, x0, x1, y0, y1)
    mf, mr, mb, ml = wf_front(x0, y0), wf_right(x1, y0), wf_back(x1, y1), wf_left(x0, y1)
    mo = Matrix.Translation((0, -0.02, 0))
    kw = dict(rim=T, reveal=0.3, grid=0.9, skip_sides=True)
    pk = dict(rim=0.02, reveal=0.02, grid=0.9, skip_bottom=False)

    def hole(wn):
        return rect(wn[0] - wn[1] / 2, wn[0] + wn[1] / 2, wn[2], wn[3])
    # ---- front: three open stalls under one timber lintel, a stone pier with a small window on the right,
    #      the hay loft above with its door and two shuttered windows
    SX0, SX1, SH = 0.55, 4.35, 2.3                           # the stall opening (wall frame: x from the left corner)
    LOFT = (3.0, 1.05, 3.05, 4.4)
    U1, U2 = (1.2, 0.75, 3.35, 4.3), (5.15, 0.75, 3.35, 4.3)
    GWIN = (5.2, 0.5, 1.15, 1.75)
    fo = [(0.0, 0.0), (SX0, 0.0), (SX0, SH), (SX1, SH), (SX1, 0.0), (W, 0.0), (W, H), (0.0, H)]
    wall_poly(p, "BldRubble", fo, [hole(LOFT), hole(U1), hole(U2), hole(GWIN)], m=mf, **kw)
    pl = [(0.0, F1 + 0.3), (SX0 + 0.2, F1 - 0.05), (SX1, F1 + 0.05), (W, F1 + 0.35), (W, H), (0.0, H)]
    wall_poly(p, "BldPlasterOchre", ragged(ext(pl, W), rng, [1, 1, 1, 0, 0, 0]), [hole(LOFT), hole(U1), hole(U2)], m=mf @ mo, **pk)
    # bare patches where the plaster has fallen
    for cx, cz, rx, rz in ((4.3, 4.6, 0.45, 0.22), (0.5, 3.6, 0.3, 0.35)):
        p.tone = 0.95
        quad(p, "BldRubble", [(cx - rx, -0.025, cz - rz), (cx + rx, -0.025, cz - rz), (cx + rx, -0.025, cz + rz), (cx - rx, -0.025, cz + rz)], (0, -1, 0), mf)
    p.tone = None
    # ---- right gable: one shuttered window in the loft, a vent below
    RU, RV = (2.1, 0.7, 3.4, 4.25), (1.3, 0.35, 1.3, 1.75)
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE), [hole(RU), hole(RV)], m=mr, **kw)
    wall_poly(p, "BldPlasterOchre", ragged(ext([(0.0, 2.9), (1.6, 2.6), (D, 3.0), (D, H), (D / 2, H + RISE), (0, H)], D), rng, [1, 1, 1, 0, 0, 0]),
              [hole(RU)], m=mr @ mo, **pk)
    # ---- back: plain stone below, plaster above, one small window
    BU = (3.0, 0.7, 3.4, 4.25)
    wall_poly(p, "BldRubble", outline(W, H), [hole(BU)], m=mb, **kw)
    wall_poly(p, "BldPlasterOchre", ragged(ext([(0.0, 3.1), (2.5, 2.7), (W, 2.95), (W, H), (0, H)], W), rng, [1, 1, 1, 0, 0]),
              [hole(BU)], m=mb @ mo, **pk)
    # ---- left gable: under the lean-to a plank door; above it bare stone
    LD = (2.1, 1.0, 2.0)
    wall_poly(p, "BldRubble", outline(D, H, gable=RISE, doors=[B2.door_notch(LD[0], LD[1], LD[2], "flat")]), [], m=ml, **kw)
    for cx, cy, sx, sy in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x1, y1, -1, -1), (x0, y1, 1, -1)):
        quoins(p, "BldStone", cx, cy, sx, sy, 0.0, H - 0.1, rng, h=0.46, long=0.58, short=0.32)
    # ---- the stalls: heavy lintel, two posts on stone pads, a gate in each outer stall, hay and a manger inside
    p.tone = 0.9
    p.box("BldTimberDark", (SX0 - 0.3, -0.12, SH), (SX1 + 0.3, 0.3, SH + 0.3), bevel=0.02, m=mf)
    for k in range(9):                                       # joist ends of the loft floor over the lintel
        xx = SX0 + 0.15 + (SX1 - SX0 - 0.3) * k / 8
        p.box("BldTimberDark", (xx - 0.07, -0.2, SH + 0.32), (xx + 0.07, 0.0, SH + 0.46), bevel=0.01, m=mf)
    p.tone = None
    posts = [SX0 + (SX1 - SX0) * k / 3 for k in (1, 2)]
    for px in posts:
        p.box("BldStone", (px - 0.16, -0.16, -0.05), (px + 0.16, 0.16, 0.12), bevel=0.02, m=mf)
        p.tone = 0.95
        p.box("BldTimber", (px - 0.1, -0.1, 0.12), (px + 0.1, 0.1, SH), bevel=0.012, m=mf)
        for sgn in (-1, 1):                                   # knee braces
            beam(p, "BldTimber", mf @ Vector((px + sgn * 0.08, 0.0, SH - 0.55)), mf @ Vector((px + sgn * 0.6, 0.0, SH - 0.02)), 0.09, bevel=0.006)
        p.tone = None
    room(p, mf, (SX0, T - 0.01, 0.06), (SX1, D - 0.35, SH), "BldRubble", tone=0.42)
    for k in range(3):                                       # stall partitions, manger, hay rack, hay on the floor
        bx0 = SX0 + (SX1 - SX0) * k / 3
        bx1 = SX0 + (SX1 - SX0) * (k + 1) / 3
        if k > 0:
            p.tone = 0.7
            p.box("BldTimber", (bx0 - 0.03, T + 0.2, 0.06), (bx0 + 0.03, D - 0.4, 1.35), m=mf)
            p.tone = None
        p.tone = 0.6
        p.box("BldTimberDark", (bx0 + 0.15, D - 0.85, 0.55), (bx1 - 0.15, D - 0.4, 0.85), bevel=0.01, m=mf)
        for j in range(7):
            xx = bx0 + 0.2 + (bx1 - bx0 - 0.4) * j / 6
            rod(p, "BldTimberDark", mf @ Vector((xx, D - 0.75, 1.05)), mf @ Vector((xx, D - 0.42, 1.75)), 0.018, segs=5)
        p.tone = None
        loose_hay(p, mf, rng, bx0 + 0.1, bx1 - 0.1, T + 0.1, D - 0.4, 0.07, n=14, h=0.14)
        loose_hay(p, mf, rng, bx0 + 0.25, bx1 - 0.25, D - 0.82, D - 0.45, 0.85, n=7, h=0.16)
    for k, ang in ((0, 0), (2, 24)):                         # low plank gates on the outer stalls (one swung open)
        bx0 = SX0 + (SX1 - SX0) * k / 3 + 0.12
        w = (SX1 - SX0) / 3 - 0.24
        door_leaf(p, leaf_m(mf, bx0, 0.05, ang, 1), w, 1, 0.12, lambda lx: 1.25, rng, brace=True)
    # hay bales and a fork just inside the middle stall
    hay_bale(p, mf @ M(((SX0 + SX1) / 2 - 0.2, 1.0, 0.07), (0, 0, 8)), rng)
    hay_bale(p, mf @ M(((SX0 + SX1) / 2 - 0.15, 1.05, 0.47), (0, 0, -5)), rng)
    # ---- the hay loft: door with one leaf open, hay inside, a hoist beam with a pulley and rope
    LX, LW, LZ0, LZ1 = LOFT[0], LOFT[1], LOFT[2], LOFT[3]
    p.tone = 0.9
    for xx in (LX - LW / 2 - 0.08, LX + LW / 2 + 0.08):
        p.box("BldTimberDark", (xx - 0.07, -0.06, LZ0 - 0.06), (xx + 0.07, 0.12, LZ1 + 0.06), m=mf)
    p.box("BldTimberDark", (LX - LW / 2 - 0.22, -0.08, LZ1), (LX + LW / 2 + 0.22, 0.14, LZ1 + 0.16), bevel=0.01, m=mf)
    p.box("BldTimberDark", (LX - LW / 2 - 0.15, -0.16, LZ0 - 0.1), (LX + LW / 2 + 0.15, 0.14, LZ0), bevel=0.01, m=mf)
    p.tone = None
    room(p, mf, (LX - LW / 2, T - 0.01, LZ0), (LX + LW / 2, T + 1.4, LZ1), "BldTimberDark", tone=0.4)
    hay_bale(p, mf @ M((LX - 0.15, T + 0.55, LZ0), (0, 0, 4)), rng, s=(0.85, 0.46, 0.38))
    hay_bale(p, mf @ M((LX + 0.1, T + 0.6, LZ0 + 0.38), (0, 0, -6)), rng, s=(0.85, 0.46, 0.38))
    loose_hay(p, mf, rng, LX - LW / 2 + 0.05, LX + LW / 2 - 0.05, -0.12, T, LZ0, n=8, h=0.12)
    door_leaf(p, leaf_m(mf, LX + LW / 2 - 0.01, 0.02, 165, -1), LW - 0.02, -1, LZ0 + 0.02, lambda lx: LZ1 - 0.02, rng, brace=True)
    HB = LZ1 + 0.42
    p.tone = 0.9
    beam(p, "BldTimberDark", mf @ Vector((LX, T, HB)), mf @ Vector((LX, -1.0, HB)), 0.16, 0.2, bevel=0.012)
    beam(p, "BldTimberDark", mf @ Vector((LX, -0.02, HB - 0.75)), mf @ Vector((LX, -0.62, HB - 0.06)), 0.09, bevel=0.008)
    p.tone = None
    PY = -0.85
    p.box("BldTimberDark", (LX - 0.035, PY - 0.07, HB - 0.38), (LX + 0.035, PY + 0.07, HB - 0.1), bevel=0.01, m=mf)
    p.cyl("BldIron", 0.06, 0.08, segs=10, m=mf @ M((LX - 0.04, PY, HB - 0.26), (0, 90, 0)))
    HZ = 1.55
    rope(p, [mf @ Vector((LX, PY - 0.055, HB - 0.26)), mf @ Vector((LX, PY - 0.055, HZ + 0.2))])
    hook = [(LX, PY - 0.055, HZ + 0.2), (LX, PY - 0.055, HZ + 0.06), (LX, PY - 0.02, HZ - 0.02), (LX, PY - 0.06, HZ - 0.075),
            (LX, PY - 0.115, HZ - 0.04), (LX, PY - 0.12, HZ + 0.01)]
    p.sweep("BldIron", [mf @ Vector(q) for q in hook], radius=0.013, segs=5)
    cl = mf @ Vector((SX1 + 0.3, -0.06, 1.0))                # rope tied off on a cleat on the pier
    rope(p, sag(mf @ Vector((LX, PY + 0.055, HB - 0.26)), cl, 0.3, 9))
    p.box("BldIron", (SX1 + 0.28, -0.09, 0.9), (SX1 + 0.32, 0.02, 1.1), m=mf)
    # ---- windows
    window(p, mf, *U1, rng, mode="ajar", glass=False)
    window(p, mf, *U2, rng, mode="open", glass=False)
    window(p, mr, *RU, rng, mode="closed", glass=False)
    window(p, mb, *BU, rng, mode="closed", glass=False)
    for mm, wn in ((mf, U1), (mf, U2)):
        p.box("BldDark", (wn[0] - wn[1] / 2 - 0.02, 0.24, wn[2]), (wn[0] + wn[1] / 2 + 0.02, 0.26, wn[3]), m=mm)
    xa, xb = GWIN[0] - GWIN[1] / 2, GWIN[0] + GWIN[1] / 2
    p.box("BldDark", (xa - 0.02, 0.24, GWIN[2]), (xb + 0.02, 0.26, GWIN[3]), m=mf)
    bars(p, mf, GWIN[0], GWIN[2], GWIN[1], GWIN[3] - GWIN[2], y=0.1, nv=2, nh=1)
    p.box("BldStone", (xa - 0.1, -0.07, GWIN[2] - 0.09), (xb + 0.1, 0.14, GWIN[2]), bevel=0.012, m=mf)
    p.box("BldTimberDark", (xa - 0.14, -0.04, GWIN[3]), (xb + 0.14, 0.12, GWIN[3] + 0.14), m=mf)
    xa, xb = RV[0] - RV[1] / 2, RV[0] + RV[1] / 2
    p.box("BldDark", (xa, 0.24, RV[2]), (xb, 0.26, RV[3]), m=mr)
    bars(p, mr, RV[0], RV[2], RV[1], RV[3] - RV[2], y=0.1, nv=2, nh=0)
    # lantern bracket and a rope coil and a horseshoe on the pier, a stone trough against it
    p.box("BldIron", (SX1 + 0.55, -0.3, 2.55), (SX1 + 0.59, 0.0, 2.59), m=mf)
    p.box("BldIron", (SX1 + 0.5, -0.36, 2.28), (SX1 + 0.64, -0.24, 2.5), m=mf)
    p.box("BldGlass", (SX1 + 0.52, -0.34, 2.31), (SX1 + 0.62, -0.26, 2.47), m=mf)
    coil = [(SX1 + 1.0 + 0.13 * math.sin(2 * PI * k / 10), -0.1 - 0.012 * (k // 10), 1.55 + 0.16 * math.cos(2 * PI * k / 10)) for k in range(21)]
    rope(p, [mf @ Vector(q) for q in coil], r=0.013, segs=4)
    p.sweep("BldIron", [mf @ Vector((SX1 + 0.6 + 0.07 * math.cos(a), -0.05, 1.9 + 0.08 * math.sin(a))) for a in [PI * (-0.2 + 1.4 * k / 9) for k in range(10)]],
            radius=0.01, segs=4)
    p.tone = 0.95
    p.box("BldStone", (SX1 + 0.25, -0.62, 0.0), (W - 0.15, -0.04, 0.55), bevel=0.03, m=mf)
    p.tone = 0.6
    p.box("BldGlass", (SX1 + 0.33, -0.55, 0.42), (W - 0.23, -0.11, 0.5), m=mf)
    p.tone = None
    p.box("BldStone", (SX0 - 0.1, -0.45, -0.3), (SX1 + 0.1, 0.0, 0.06), bevel=0.02, m=mf)   # sill of setts along the stalls
    # ---- main roof: ridge along X, coppi, rafter ends, a chimney
    zr = H + RISE
    pitch = math.atan2(RISE, D / 2)
    for s in (-1, 1):
        mt, width = frame((x0 - 0.35, 0, zr), (x1 + 0.35, 0, zr), (0, s), pitch)
        run = (D / 2 + 0.45) / math.cos(pitch)
        coppo_slope2(p, mt, width, run, rng, px=0.26, cl=0.44)
        k = 0.3
        while k < width - 0.2:
            p.tone = 1.0 + rng.uniform(-0.1, 0.06)
            p.box("BldTimber", (k - 0.045, run - 0.85, -0.2), (k + 0.045, run - 0.04, -0.075), m=mt)
            k += 0.6
        p.tone = None
    ridge_tiles(p, (x0 - 0.37, 0, zr + 0.06), (x1 + 0.37, 0, zr + 0.06), rng)
    cx, cy = x0 + 1.0, 0.9
    p.box("BldRubble", (cx - 0.3, cy - 0.27, zr - 0.8), (cx + 0.3, cy + 0.27, zr + 0.5))
    p.box("BldStone", (cx - 0.36, cy - 0.33, zr + 0.5), (cx + 0.36, cy + 0.33, zr + 0.56), bevel=0.01)
    for sx_, sy_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        p.box("BldCoppo", (cx + sx_ * 0.22 - 0.06, cy + sy_ * 0.19 - 0.06, zr + 0.56), (cx + sx_ * 0.22 + 0.06, cy + sy_ * 0.19 + 0.06, zr + 0.74))
    p.box("BldDark", (cx - 0.15, cy - 0.12, zr + 0.561), (cx + 0.15, cy + 0.12, zr + 0.57))
    p.box("BldStoneDark", (cx - 0.4, cy - 0.37, zr + 0.74), (cx + 0.4, cy + 0.37, zr + 0.79), bevel=0.01)
    # ---- lean-to on -X: tiled roof falling away from the gable on three posts; under it bales, saddles, a barrel
    LX0, LZW, LZO = -4.25, 2.95, 2.25                         # outer edge x, height at the wall, at the outer edge
    lp = math.atan2(LZW - LZO, x0 - LX0)
    mt, width = frame((x0 + 0.02, y0 - 0.35, LZW), (x0 + 0.02, y1 + 0.3, LZW), (-1, 0), lp)
    run = (x0 - LX0 + 0.35) / math.cos(lp)
    coppo_slope2(p, mt, width, run, rng, px=0.26, cl=0.44)
    k = 0.25
    while k < width - 0.15:
        p.tone = 1.0 + rng.uniform(-0.1, 0.06)
        p.box("BldTimber", (k - 0.05, 0.0, -0.21), (k + 0.05, run - 0.05, -0.085), m=mt)
        k += 0.7
    p.tone = None
    PXo = LX0 + 0.2
    for py in (y0 - 0.15, 0.0, y1 - 0.15):
        ztop = LZW - (x0 - PXo) * math.tan(lp) - 0.2
        p.box("BldStone", (PXo - 0.15, py - 0.15, -0.05), (PXo + 0.15, py + 0.15, 0.12), bevel=0.02)
        pole(p, (PXo, py, 0.1), (PXo, py, ztop), 0.085, rng, taper=0.92)
    beam(p, "BldTimberDark", (PXo, y0 - 0.32, LZW - (x0 - PXo) * math.tan(lp) - 0.12), (PXo, y1 + 0.25, LZW - (x0 - PXo) * math.tan(lp) - 0.12), 0.15, 0.18)
    beam(p, "BldTimberDark", (x0, y0 - 0.32, LZW - 0.1), (x0, y1 + 0.25, LZW - 0.1), 0.15, 0.16)
    p.tone = 0.9
    p.box("BldStoneDark", (LX0, y0 - 0.2, -0.3), (x0, y1, 0.04), bevel=0.02)            # flagged floor under the lean-to
    p.tone = None
    # plank door in the gable (shut)
    p.box("BldDark", (LD[0] - LD[1] / 2 - 0.02, 0.26, 0.0), (LD[0] + LD[1] / 2 + 0.02, 0.28, LD[2] + 0.02), m=ml)
    door_leaf(p, leaf_m(ml, LD[0] - LD[1] / 2 + 0.01, 0.24, 0, 1), LD[1] - 0.02, 1, 0.05, lambda lx: LD[2] - 0.01, rng, brace=False)
    p.box("BldTimberDark", (LD[0] - LD[1] / 2 - 0.2, -0.05, LD[2]), (LD[0] + LD[1] / 2 + 0.2, 0.2, LD[2] + 0.18), bevel=0.01, m=ml)
    # bales stacked against the back, a saddle rail with two pack saddles, a barrel, sacks
    for (bx, by, bz, yaw) in ((-3.5, 1.55, 0.04, 90), (-2.6, 1.55, 0.04, 92), (-3.05, 1.55, 0.44, 88), (-3.6, 0.85, 0.04, 85)):
        hay_bale(p, M((bx, by, bz), (0, 0, yaw)), rng)
    p.tone = 0.9
    beam(p, "BldTimberDark", (x0 - 0.05, -0.9, 1.05), (x0 - 1.3, -0.9, 1.05), 0.08, 0.08)
    pole(p, (x0 - 1.3, -0.9, 0.04), (x0 - 1.3, -0.9, 1.05), 0.04, rng)
    p.tone = None
    saddle(p, M((x0 - 0.55, -0.9, 1.07), (0, 0, 0)), rng)
    saddle(p, M((x0 - 1.05, -0.9, 1.07), (0, 0, 4)), rng)
    barrel(p, M((-3.75, -1.45, 0.04)), rng, h=0.78, r=0.26)
    sack(p, M((-3.25, -1.6, 0.04), (0, 0, 30)), rng)
    sack(p, M((-2.95, -1.55, 0.04), (0, 0, -20)), rng, s=0.9)
    rope(p, [(x0 - 0.06, 0.6 + 0.14 * math.sin(2 * PI * k / 10), 1.6 + 0.16 * math.cos(2 * PI * k / 10)) for k in range(21)], r=0.013, segs=4)
    # a vine climbing the front corner by the loft
    stem = [(x1 - 0.25 + 0.05 * math.sin(i), y0 - 0.06, 0.1 + 3.6 * i / 14) for i in range(15)]
    p.tone = 0.7
    p.sweep("BldTimberDark", stem, radius=lambda t: 0.03 - 0.015 * t, segs=4)
    p.tone = None
    for _ in range(46):
        t = rng.uniform(0.2, 1.0)
        c = Vector((x1 - 0.25 + rng.uniform(-0.45, 0.25), y0 - 0.09, 0.1 + 3.6 * t + rng.uniform(-0.2, 0.3)))
        if c.x > x1 - 0.05:
            continue
        B2.vine_leaf(p, c, Vector((0, -1, 0.15)).normalized(), rng, s=0.085)
    return B.finish(p, parent, rng)


def market_stall(parent, rng):
    """Adam's target (13 Dec): a trestle table under a red and cream striped linen awning on four rough
    poles, scalloped hem tied at the corners, a brass hanging scale, a tub, a basket, a stool, a sack and a
    coiled rope on the ground. The table top is 0.84 m, 2.4 x 0.9 m, so the game's displays sit on it."""
    p = BPart("market_stall")
    W, D, TH = 2.4, 0.9, 0.84
    # ---- table: planked top, two trestles with a stretcher
    p.tone = 1.0
    n = 5
    for k in range(n):
        y0 = -D / 2 + D * k / n + 0.004
        p.tone = 1.0 + rng.uniform(-0.12, 0.08)
        p.box("BldTimber", (-W / 2 + rng.uniform(-0.02, 0.02), y0, TH - 0.045), (W / 2 + rng.uniform(-0.02, 0.02), y0 + D / n - 0.008, TH), bevel=0.006)
    p.tone = 0.85
    for x in (-0.82, 0.82):
        p.box("BldTimber", (x - 0.05, -D / 2 + 0.04, TH - 0.12), (x + 0.05, D / 2 - 0.04, TH - 0.045), bevel=0.005)
        for sy in (-1, 1):
            beam(p, "BldTimber", Vector((x, sy * 0.06, TH - 0.1)), Vector((x + 0.0, sy * 0.40, 0.0)), 0.06, bevel=0.005)
            beam(p, "BldTimber", Vector((x, sy * 0.06, TH - 0.1)), Vector((x + sy * 0.0, sy * 0.40, 0.0)), 0.06, bevel=0.005)
    beam(p, "BldTimber", Vector((-0.82, 0, 0.32)), Vector((0.82, 0, 0.32)), 0.05, bevel=0.005)
    p.tone = None
    # ---- four poles: back ones taller, the awning slopes down to the front
    PX, PYF, PYB, ZF, ZB = 1.32, -0.62, 0.62, 2.05, 2.32
    tops = {}
    for sx in (-1, 1):
        for fy, zt in ((PYF, ZF), (PYB, ZB)):
            a = Vector((sx * PX, fy, 0.0))
            b = Vector((sx * PX + rng.uniform(-0.015, 0.015), fy, zt - 0.03))
            pole(p, a, b, 0.042, rng, taper=0.8)
            tops[(sx, fy)] = Vector((sx * PX, fy, zt))
            p.tone = 0.8
            p.box("BldStone", (sx * PX - 0.09, fy - 0.09, -0.04), (sx * PX + 0.09, fy + 0.09, 0.03), bevel=0.015)
            p.tone = None
        # side rail that braces each pair, and a ridge pole along the back and front
        beam(p, "BldTimber", Vector((sx * PX, PYF, ZF - 0.12)), Vector((sx * PX, PYB, ZB - 0.12)), 0.055, bevel=0.005)
        beam(p, "BldTimber", Vector((sx * PX, PYF, 0.5)), Vector((sx * PX, PYB, 0.5)), 0.045, bevel=0.005)
    for fy, zt in ((PYF, ZF), (PYB, ZB)):
        pole(p, Vector((-PX + 0.05, fy, zt - 0.17)), Vector((PX - 0.05, fy, zt - 0.17)), 0.035, rng, taper=0.95)
    # ---- the awning: stripes run front to back, sagging between the poles, past the poles at each side
    OX, OB, OF = 0.12, 0.12, 0.05
    X0, X1 = -PX - OX, PX + OX
    Y0, Y1 = PYB + OB, PYF - OF
    ns = 9
    sw = (X1 - X0) / ns

    def zc(x, y):
        v = (Y0 - y) / (Y0 - Y1)
        base = ZB + 0.07 + (ZF - ZB) * v
        u = (x - X0) / (X1 - X0)
        return base - 0.07 * math.sin(PI * u) * math.sin(PI * min(1.0, v)) - 0.015 * math.sin(PI * u * ns) ** 2
    nv = 8
    for i in range(ns):
        mat = "BldStripeRed" if i % 2 == 0 else "BldLinen"
        for sub in range(2):
            xa = X0 + sw * (i + sub / 2)
            xb = xa + sw / 2
            for j in range(nv):
                ya = Y0 + (Y1 - Y0) * j / nv
                yb = Y0 + (Y1 - Y0) * (j + 1) / nv
                p.tone = 1.0 + rng.uniform(-0.04, 0.03)
                quad(p, mat, [(xa, ya, zc(xa, ya)), (xb, ya, zc(xb, ya)), (xb, yb, zc(xb, yb)), (xa, yb, zc(xa, yb))], (0, 0, 1))
    p.tone = None
    # scalloped valance hanging from the front edge and down both sides
    drop, sc = 0.2, 0.08

    def hem(pts_top, nrm, mats):
        for k in range(len(pts_top) - 1):
            a, b = Vector(pts_top[k]), Vector(pts_top[k + 1])
            mat = mats(k)
            segs = 5
            for s_ in range(segs):
                t0, t1 = s_ / segs, (s_ + 1) / segs
                pa, pb = a.lerp(b, t0), a.lerp(b, t1)
                da = drop - sc * (1 - math.sin(PI * t0))
                db = drop - sc * (1 - math.sin(PI * t1))
                quad(p, mat, [pa, pb, pb - Vector((0, 0, db)), pa - Vector((0, 0, da))], nrm)
    front = [(X0 + sw * i, Y1, zc(X0 + sw * i, Y1)) for i in range(ns + 1)]
    hem(front, (0, -1, 0), lambda k: "BldStripeRed" if k % 2 == 0 else "BldLinen")
    for sx, xx in ((-1, X0), (1, X1)):
        nside = 4
        side = [(xx, Y0 + (Y1 - Y0) * k / nside, zc(xx, Y0 + (Y1 - Y0) * k / nside)) for k in range(nside + 1)]
        hem(side, (sx, 0, 0), lambda k: "BldStripeRed")
    # rope ties at the four corners
    for (sx, fy), t in tops.items():
        lash(p, t - Vector((0, 0, 0.3)), (0, 0, 1), 0.04, rng, turns=3)
    for sx in (-1, 1):
        a = Vector((sx * X1, Y1, zc(sx * X1, Y1) - 0.02))
        rope(p, sag(a, (sx * (PX + 0.02), PYF, ZF - 0.25), 0.03, n=5), r=0.008)
    # ---- brass scale hanging from an arm on the front-right pole
    arm0 = Vector((PX, PYF, 1.62))
    arm1 = Vector((PX + 0.0, PYF - 0.32, 1.62))
    beam(p, "BldTimberDark", arm0, arm1, 0.04, bevel=0.004)
    hook = arm1 + Vector((0, 0.03, -0.02))
    p.tone = 0.9
    rod(p, "BldIron", hook, hook - Vector((0, 0, 0.14)), 0.006, segs=5)
    bar0, bar1 = hook - Vector((0.13, 0, 0.14)), hook + Vector((0.13, 0, -0.14))
    rod(p, "BldBronze", bar0, bar1, 0.008, segs=6)
    for end in (bar0, bar1):
        for dx, dy in ((0.07, 0), (-0.035, 0.06), (-0.035, -0.06)):
            rod(p, "BldIron", end, end + Vector((dx, dy, -0.22)), 0.0025, segs=3)
        pan = end - Vector((0, 0, 0.24))
        p.lathe("BldBronze", [(0.0, 0.0), (0.06, 0.004), (0.085, 0.03), (0.088, 0.034)], segs=14, m=Matrix.Translation(pan))
    p.tone = None
    # ---- on the ground: a stave tub, a wicker basket, a stool, a sack, a coil of rope
    barrel(p, Matrix.Translation((-PX - 0.42, -0.1, 0)), rng, h=0.36, r=0.25)
    bm = Matrix.Translation((-PX - 0.2, -0.62, 0))
    p.tone = 1.0
    p.lathe("BldWicker", [(0.13, 0.0), (0.17, 0.12), (0.19, 0.28), (0.18, 0.3)], segs=16, m=bm)
    p.lathe("BldWicker", [(0.0, 0.02), (0.13, 0.02)], segs=16, m=bm, smooth=False)
    p.sweep("BldWicker", [Vector((-0.17, 0, 0.29)), Vector((-0.12, 0, 0.45)), Vector((0, 0, 0.5)), Vector((0.12, 0, 0.45)), Vector((0.17, 0, 0.29))], radius=0.012, segs=4, m=bm)
    sm = Matrix.Translation((0.25, -0.95, 0))
    p.tone = 0.95
    p.box("BldTimber", (-0.16, -0.12, 0.36), (0.16, 0.12, 0.41), bevel=0.01, m=sm)
    for sx in (-1, 1):
        for sy in (-1, 1):
            beam(p, "BldTimber", sm @ Vector((sx * 0.11, sy * 0.07, 0.37)), sm @ Vector((sx * 0.14, sy * 0.10, 0.0)), 0.03, bevel=0.003)
    beam(p, "BldTimber", sm @ Vector((-0.12, 0, 0.14)), sm @ Vector((0.12, 0, 0.14)), 0.022, bevel=0.002)
    p.tone = None
    sack(p, Matrix.Translation((PX + 0.2, -0.2, 0)) @ Matrix.Rotation(1.3, 4, "Z"), rng, s=0.9)
    cm = Matrix.Translation((PX - 0.35, -1.05, 0))
    for k in range(4):
        r = 0.16 - k * 0.012
        pts = [Vector((r * math.cos(2 * PI * i / 16), r * math.sin(2 * PI * i / 16), 0.014 + k * 0.022)) for i in range(17)]
        p.sweep("BldRope", pts, radius=0.013, segs=5, m=cm)
    return B.finish(p, parent, rng)


PIECES = [
    ("mule_stable", mule_stable, dict(
        desc="Mule stable (stalla) for the town's mules, after Adam's reference picture, cut to his footprint: a two-storey "
             "Ligurian building 6 x 4.2 m, rubble stone below with three open stalls under one heavy timber lintel (two posts "
             "with knee braces, plank gates on the outer stalls, mangers, hay racks and hay inside), ochre plaster with fallen "
             "patches on the hay loft above, a loft door with one leaf open and bales inside, a hoist beam with a pulley, rope "
             "and hook, shuttered windows, a stone trough, a lantern, a vine on the corner, terracotta tile roof and chimney. "
             "On -X a tiled lean-to on three posts over hay bales, two pack saddles on a rail, a barrel and sacks.",
        pivot="centre of the whole footprint (stone block plus lean-to) at ground level: the stone block is x = -1.7 to 4.3, "
              "the lean-to x = -4.3 to -1.7, z = -2.1 to 2.1 (Godot)",
        ground=True, ao_dist=0.8,
        plinth="plain stone base from y = -1.2 to 0 under the 6 x 4.2 m stone block; the lean-to posts stand on stone pads "
               "and its flagged floor goes 0.3 m down: it wants level ground",
        notes="Fronts face +Z. The trough and the setts reach 0.6 m in front of the wall; the hoist beam sticks out 1.0 m at "
              "about 4.8 m up. No mules are modelled (the game draws no animals yet).")),
    ("market_stall", market_stall, dict(
        desc="Market stall after Adam's target picture (13 Dec 2026): 2.4 x 0.9 m planked trestle table (top 0.84 m) under a "
             "red and cream striped linen awning on four rough poles on stone pads, scalloped hem front and sides, rope ties, "
             "a brass hanging scale on an arm, a stave tub, a wicker basket, a stool, a sack and a coiled rope.",
        pivot="centre of the table at ground level", ground=True, ao_dist=0.35, rays=24,
        notes="Fronts face +Z. Displays go on the table at y 0.84, x = +-0.55. Stripes: slots BldStripeRed (red) and BldLinen (cream).")),
]


ONLY = [a.split('=')[1] for a in sys.argv if a.startswith('--only=')]


def main():
    entries = {}
    for name, fn, info in PIECES:
        if ONLY and name not in ONLY:
            continue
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
        "about": "Buildings pack 3: the mule stable, made like packs 1 and 2 (tools/kit/props/buildings3.py). Same "
                 "conventions: metres, +Y up, fronts face +Z, contact shading in the vertex colour, shared outside "
                 "textures (no new texture files). New flat colours: BldHay (double-sided), BldLeather.",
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
