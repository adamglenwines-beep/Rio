"""Borgo prop kit, group D: street furniture.

Run:  python3 tools/kit/props/street.py [--render godot/screenshots/kit-props] [--only name,name]
Writes godot/kit/props/street/*.glb and the "street" section of godot/data/kit_props.json.
These sit beside the code-drawn props in scripts/props.gd for comparison; nothing there changes.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
from common import M, Matrix, Part, Piece, Vector, bake_ao, node, instance  # noqa: E402
import resources as RES  # noqa: E402  (crates for the loaded handcart)

C.COLOURS.setdefault("Flower", ((0.80, 0.10, 0.16), 0.7, {}))
C.SLOT_NOTES.setdefault("Flower", "flowers in planters (geranium red)")


def prep():
    C.set_preview_colour("Wood", (0.50, 0.37, 0.25))


def disc(p, mat, r, z, segs, m=None):
    vs = [(r * math.cos(2 * math.pi * i / segs + math.pi / segs), r * math.sin(2 * math.pi * i / segs + math.pi / segs), z)
          for i in range(segs)]
    p.add(mat, vs, [tuple(range(segs))], m, False)


def ccw(prof):
    a = sum(prof[i][0] * prof[(i + 1) % len(prof)][1] - prof[(i + 1) % len(prof)][0] * prof[i][1]
            for i in range(len(prof)))
    return prof if a > 0 else list(reversed(prof))


def sq(r):
    return ccw([(-r, -r), (r, -r), (r, r), (-r, r)])


# ---------------------------------------------------------------- benches

def bench_stone():
    prep()
    rng = random.Random(1)
    p = Part("BenchStone")
    for x in (-0.6, 0.6):
        p.rbox("Stone", (0.14, 0.38, 0.37), rng, bevel=0.015, jitter=0.006, m=M((x, 0.02, 0.0)))
    p.rbox("Stone", (1.65, 0.46, 0.09), rng, bevel=0.02, jitter=0.006, cuts=1, m=M((0, 0, 0.37)))
    ob = p.finish()
    bake_ao(ob, dist=0.25, rays=12)
    return [ob]


def bench_wood():
    prep()
    C.set_preview_colour("WoodPaint", (0.20, 0.38, 0.27))
    p = Part("BenchWood")
    Lb = 1.6
    # cast iron side frames: front leg, seat rail, back leg rising into the back support
    for x in (-Lb / 2 + 0.1, Lb / 2 - 0.1):
        prof = sq(0.017)
        seat = [Vector((x, -0.24, 0.0)), Vector((x, -0.23, 0.2)), Vector((x, -0.22, 0.42)), Vector((x, 0.0, 0.43)),
                Vector((x, 0.2, 0.42))]
        p.sweep("Iron", seat, profile=prof, up=(1, 0, 0), smooth=False)
        back = [Vector((x, 0.16, 0.0)), Vector((x, 0.19, 0.25)), Vector((x, 0.2, 0.42)), Vector((x, 0.25, 0.62)),
                Vector((x, 0.31, 0.85))]
        p.sweep("Iron", back, profile=prof, up=(1, 0, 0), smooth=False)
        # armrest with a scroll end
        arm = [Vector((x, 0.22, 0.6)), Vector((x, 0.0, 0.64)), Vector((x, -0.2, 0.63)), Vector((x, -0.25, 0.6)),
               Vector((x, -0.24, 0.55)), Vector((x, -0.2, 0.56))]
        p.sweep("Iron", arm, profile=sq(0.014), up=(1, 0, 0), smooth=False)
        p.sweep("Iron", [Vector((x, -0.235, 0.42)), Vector((x, -0.235, 0.55))], profile=sq(0.012), up=(1, 0, 0), smooth=False)
        # feet
        for y in (-0.24, 0.16):
            p.box("Iron", (x - 0.03, y - 0.04, 0), (x + 0.03, y + 0.04, 0.02), bevel=0.005)
    # seat slats
    for k in range(5):
        y = -0.23 + k * 0.09
        p.box("WoodPaint", (-Lb / 2, y, 0.43), (Lb / 2, y + 0.075, 0.46), bevel=0.006)
    # back slats, tilted
    tilt = Matrix.Rotation(math.radians(-14), 4, "X")
    for k in range(3):
        z = 0.52 + k * 0.11
        y = 0.22 + (z - 0.42) * 0.3
        p.box("WoodPaint", (-Lb / 2, -0.014, -0.04), (Lb / 2, 0.014, 0.04), bevel=0.006, m=M((0, y + 0.03, z + 0.03)) @ tilt)
    ob = p.finish()
    bake_ao(ob, dist=0.2, rays=12)
    return [ob]


# ---------------------------------------------------------------- lamps

def lantern(p, m, hanging=False):
    """Four-sided Ligurian lantern, flaring towards the top, glass panes glowing."""
    h = 0.46
    rb, rt = 0.1, 0.15
    z0 = 0.0
    # frame corners
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        c0 = Vector((rb * math.sqrt(2) * math.cos(a), rb * math.sqrt(2) * math.sin(a), z0 + 0.05))
        c1 = Vector((rt * math.sqrt(2) * math.cos(a), rt * math.sqrt(2) * math.sin(a), z0 + h - 0.08))
        p.sweep("Iron", [c0, c1], profile=sq(0.009), up=(0, 0, 1) if False else None, m=m, smooth=False)
    # glass: frustum of four panes
    pts = []
    for (r, z) in ((rb - 0.004, z0 + 0.05), (rt - 0.004, z0 + h - 0.08)):
        pts.append([(r * s1, r * s2, z) for (s1, s2) in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    vs = pts[0] + pts[1]
    faces = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    p.add("LampGlow", vs, faces, m, False)
    # base pan and bottom
    p.cyl("Iron", rb + 0.02, 0.05, 4, m=m @ M((0, 0, z0), (0, 0, 45)) if m is not None else M((0, 0, z0), (0, 0, 45)),
          r2=rb + 0.01, smooth=False)
    p.cyl("Iron", 0.03, 0.06, 8, m=(m @ M((0, 0, z0 - 0.06))) if m is not None else M((0, 0, z0 - 0.06)), r2=0.015)
    # roof: flared hood and cap
    top = z0 + h - 0.08
    mm = (lambda mt: m @ mt) if m is not None else (lambda mt: mt)
    p.cyl("Iron", rt + 0.04, 0.025, 4, m=mm(M((0, 0, top), (0, 0, 45))), r2=rt + 0.05, smooth=False)
    p.cyl("Iron", (rt + 0.05) * 1.0, 0.11, 4, m=mm(M((0, 0, top + 0.025), (0, 0, 45))), r2=0.035, smooth=False,
          cap=(True, False))
    p.sphere("Iron", 0.028, 8, 5, m=mm(M((0, 0, top + 0.16))))
    if hanging:
        ring = [Vector((0, 0.03 * math.cos(a), top + 0.22 + 0.03 * math.sin(a))) for a in [2 * math.pi * k / 10 for k in range(10)]]
        p.sweep("Iron", ring, radius=0.006, segs=4, closed=True, caps=False, m=m)
    else:
        p.cyl("Iron", 0.035, 0.08, 8, m=mm(M((0, 0, -0.06 - 0.08))))


def lamp_post_base(p, H):
    # stone plinth, iron base, tapering fluted shaft, collar
    p.box("Stone", (-0.22, -0.22, 0), (0.22, 0.22, 0.12), bevel=0.02)
    p.lathe("Iron", [(0.15, 0.12), (0.15, 0.2), (0.11, 0.26), (0.09, 0.34), (0.1, 0.42), (0.065, 0.5)], 16,
            cap_bottom=True, cap_top=True)
    p.lathe("Iron", [(0.06, 0.5), (0.045, H - 0.12)], 16, rfn=lambda i, j, a, r: r - (0.004 if i % 2 else 0.0),
            smooth=True)
    p.lathe("Iron", [(0.045, H - 0.12), (0.07, H - 0.09), (0.07, H - 0.06), (0.04, H - 0.04), (0.0, H - 0.04)], 16,
            smooth=False)


def lamp_post():
    prep()
    p = Part("LampPost")
    H = 3.2
    lamp_post_base(p, H)
    lantern(p, M((0, 0, H + 0.14)))
    ob = p.finish()
    bake_ao(ob, dist=0.2, rays=12)
    return [ob]


def lamp_post_arm():
    prep()
    p = Part("LampPostArm")
    H = 3.5
    lamp_post_base(p, H)
    # single arm curving out over the street (-Y) with a scroll brace under it
    arm = [Vector((0, -0.02 - 0.62 * t, H - 0.3 + 0.28 * math.sin(t * math.pi / 2))) for t in [k / 8 for k in range(9)]]
    p.sweep("Iron", arm, radius=0.022, segs=8)
    brace = []
    for k in range(14):
        t = k / 13
        a = t * 1.6 * math.pi
        brace.append(Vector((0, -0.04 - 0.36 * t - 0.05 * math.sin(a), H - 0.75 + 0.42 * t + 0.05 * math.cos(a) - 0.05)))
    p.sweep("Iron", brace, radius=0.011, segs=6)
    tip = arm[-1]
    p.cyl("Iron", 0.008, 0.2, 6, m=M((tip.x, tip.y, tip.z - 0.2)))
    lantern(p, M((tip.x, tip.y, tip.z - 0.2 - 0.47 - 0.22 + 0.2)), hanging=True)
    ob = p.finish()
    bake_ao(ob, dist=0.2, rays=12)
    return [ob]


# ---------------------------------------------------------------- water

def bucket_into(p, m):
    p.lathe("Wood", [(0.0, 0.0), (0.11, 0.0), (0.11, 0.005), (0.135, 0.26), (0.125, 0.26), (0.098, 0.02), (0.0, 0.02)],
            16, m=m, rfn=lambda i, j, a, r: r - (0.002 if i % 2 else 0) if j in (2, 3) else r)
    for z in (0.05, 0.21):
        r0 = 0.11 + 0.025 * z / 0.26 + 0.003
        p.lathe("Iron", [(r0 - 0.004, z), (r0, z), (r0, z + 0.02), (r0 - 0.004, z + 0.02)], 16, m=m, smooth=False)
    handle = [Vector((0.135 * math.cos(a), 0, 0.24 + 0.14 * math.sin(a))) for a in [math.pi * k / 10 for k in range(11)]]
    p.sweep("Iron", handle, radius=0.005, segs=4, m=m)


def well():
    prep()
    rng = random.Random(6)
    p = Part("Well")
    Ro, Ri = 0.72, 0.5
    courses = 3
    ch = 0.24
    for c in range(courses):
        n = 9
        for k in range(n):
            a = 2 * math.pi * (k + 0.5 * (c % 2)) / n + rng.uniform(-0.04, 0.04)
            rm = (Ro + Ri) / 2
            wlen = 2 * math.pi * Ro / n - 0.015
            p.rbox("Stone", (wlen, Ro - Ri, ch - 0.012), rng, bevel=0.02, jitter=0.008, cuts=0,
                   m=M((rm * math.cos(a), rm * math.sin(a), c * ch), (0, 0, math.degrees(a) + 90)))
    # coping ring and dark inner face
    top = courses * ch
    p.lathe("Stone", [(Ri - 0.04, top), (Ro + 0.04, top), (Ro + 0.05, top + 0.05), (Ro + 0.03, top + 0.11),
                      (Ri - 0.03, top + 0.11), (Ri - 0.04, top + 0.06), (Ri - 0.04, top)], 32, smooth=False)
    p.lathe("Stone", [(Ri - 0.01, top), (Ri - 0.01, 0.05)], 24, smooth=True)
    disc(p, "Water", Ri - 0.01, 0.05, 24)
    # timber frame: two posts, beam, iron pulley, rope, bucket on the coping
    for x in (-(Ro - 0.08), Ro - 0.08):
        p.box("Wood", (x - 0.07, -0.07, top + 0.11), (x + 0.07, 0.07, 2.05), bevel=0.012)
        for s in (-1, 1):   # knee braces
            p.box("Wood", (-0.03, -0.035, -0.25), (0.03, 0.035, 0.25), bevel=0.006,
                  m=M((x - math.copysign(0.18, x), 0, 1.82), (0, math.copysign(45, x) * 1, 0)))
            break
    p.box("Wood", (-Ro - 0.04, -0.08, 2.05), (Ro + 0.04, 0.08, 2.19), bevel=0.014)
    # pulley block and wheel
    p.box("Iron", (-0.02, -0.03, 1.86), (0.02, 0.03, 2.05))
    wheel = Matrix.Rotation(math.radians(90), 4, "Y")
    p.cyl("Iron", 0.12, 0.03, 16, m=M((-0.015, 0, 1.86)) @ wheel)
    p.cyl("Iron", 0.02, 0.05, 8, m=M((-0.025, 0, 1.86)) @ wheel)
    # rope: from the wheel down to the bucket handle (one side) and down into the well (other side)
    bx, by = Ri + 0.1, -0.12
    p.sweep("Rope", [Vector((0, -0.12, 1.86)), Vector((0, -0.12, 1.4)), Vector((bx * 0.6, by, 1.05)), Vector((bx, by, top + 0.11 + 0.38))],
            radius=0.008, segs=5)
    p.sweep("Rope", [Vector((0, 0.12, 1.86)), Vector((0, 0.12, 0.06))], radius=0.008, segs=5)
    bucket_into(p, M((bx, by, top + 0.11), (0, 0, 20)))
    ob = p.finish()
    bake_ao(ob, dist=0.3, rays=16)
    return [ob]


def fountain_basin():
    prep()
    p = Part("FountainBasin")
    R = 0.8
    # octagonal moulded basin: plinth step, wall with rolled rim
    p.lathe("Stone", [(R + 0.12, 0.0), (R + 0.12, 0.1), (R + 0.02, 0.12), (R, 0.16), (R + 0.01, 0.42),
                      (R + 0.06, 0.46), (R + 0.06, 0.52), (R - 0.03, 0.54), (R - 0.12, 0.52), (R - 0.12, 0.3)], 8,
            smooth=False, cap_bottom=True)
    disc(p, "Water", (R - 0.12) / math.cos(math.pi / 8) * math.cos(math.pi / 8), 0.42, 8)
    # central column with a small cup and four bronze-ish spouts
    p.lathe("Stone", [(0.17, 0.42), (0.13, 0.5), (0.1, 0.56), (0.09, 1.05), (0.12, 1.1), (0.2, 1.15), (0.21, 1.2),
                      (0.17, 1.22), (0.0, 1.22)], 12)
    p.sphere("Stone", (0.09, 0.09, 0.11), 10, 6, m=M((0, 0, 1.3)))
    for k in range(4):
        a = k * 90
        p.cyl("Iron", 0.012, 0.16, 6, m=M((0, 0, 0.92), (0, 0, a)) @ M((0.08, 0, 0), (0, 80, 0)))
    ob = p.finish()
    bake_ao(ob, dist=0.3, rays=16)
    return [ob]


def trough():
    prep()
    rng = random.Random(3)
    p = Part("Trough")
    Lt, Wt, Ht = 1.8, 0.62, 0.55
    t = 0.09
    p.rbox("Stone", (Lt, Wt, 0.1), rng, bevel=0.02, jitter=0.004)
    for s in (-1, 1):
        p.rbox("Stone", (Lt, t, Ht - 0.1), rng, bevel=0.02, jitter=0.004, m=M((0, s * (Wt / 2 - t / 2), 0.1)))
        p.rbox("Stone", (t, Wt - 2 * t, Ht - 0.1), rng, bevel=0.02, jitter=0.004, m=M((s * (Lt / 2 - t / 2), 0, 0.1)))
    p.box("Water", (-Lt / 2 + t, -Wt / 2 + t, Ht - 0.1), (Lt / 2 - t, Wt / 2 - t, Ht - 0.1))
    # spout pillar at the +X end with an iron spout
    p.rbox("Stone", (0.3, 0.3, 1.05), rng, bevel=0.025, jitter=0.004, m=M((Lt / 2 + 0.17, 0.0, 0)))
    p.rbox("Stone", (0.36, 0.36, 0.08), rng, bevel=0.02, jitter=0.003, m=M((Lt / 2 + 0.17, 0.0, 1.05)))
    p.cyl("Iron", 0.015, 0.2, 8, m=M((Lt / 2 + 0.03, 0, 0.82), (0, -100, 0)))
    ob = p.finish()
    bake_ao(ob, dist=0.3, rays=12)
    return [ob]


# ---------------------------------------------------------------- steps

RISE, TREAD = 0.16, 0.33


def steps_piece(n, width):
    def build():
        prep()
        rng = random.Random(n * 10 + int(width * 10))
        D = n * TREAD
        p = Part("Steps")
        y0 = -D / 2
        pieces = 1 if width < 2 else 2
        for k in range(n):
            top = (k + 1) * RISE
            yf = y0 + k * TREAD
            x = -width / 2
            for j in range(pieces):
                w = width / pieces
                x0, x1 = x + j * w + 0.003, x + (j + 1) * w - 0.003
                if pieces > 1 and j == 0:
                    x1 += rng.uniform(-0.15, 0.15)
                if pieces > 1 and j == 1:
                    x0 = p_last + 0.006
                hz = top + rng.uniform(-0.006, 0.004)
                p.box("Stone", (x0, yf, 0.0), (x1, yf + TREAD + (0.02 if k < n - 1 else 0.0), hz), bevel=0.018,
                      m=M((0, 0, 0), (0, rng.uniform(-0.15, 0.15), 0)))
                p_last = x1
        steps = p.finish(name="Plain_steps")
        bake_ao(steps, dist=0.3, rays=12)
        plain = node("Plain")
        steps.parent = plain
        sw = node("SideWall")
        instance(steps, "SideWall_steps", sw)
        # low wall on the +X side with a raking coping slab
        w = Part("Wall")
        wx0, wx1 = width / 2, width / 2 + 0.32
        hw = 0.55
        yb = D / 2
        zf, zb = hw, n * RISE + hw - RISE * 0.5
        vs = [(wx0, y0, 0), (wx1, y0, 0), (wx1, yb, 0), (wx0, yb, 0), (wx0, y0, zf), (wx1, y0, zf), (wx1, yb, zb), (wx0, yb, zb)]
        faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        w.add("Stone", vs, faces, smooth=False)
        # rough stones proud of the wall faces
        for side_x, sgn in ((wx0, -1), (wx1, 1)):
            for i in range(int(D / 0.35) + 1):
                for jz in range(4):
                    yy = y0 + 0.18 + i * 0.35 + (0.17 if jz % 2 else 0) + rng.uniform(-0.04, 0.04)
                    if yy > yb - 0.15:
                        continue
                    ztop = zf + (zb - zf) * (yy - y0) / D
                    zz = 0.06 + jz * 0.14
                    if zz > ztop - 0.12:
                        continue
                    s = rng.uniform(0.18, 0.28)
                    w.rbox("Stone", (0.03, s, 0.1), rng, bevel=0.01, jitter=0.006,
                           m=M((side_x + sgn * 0.008, yy, zz)))
        ang = math.degrees(math.atan2(zb - zf, D))
        L_c = math.hypot(D, zb - zf) + 0.04
        w.box("Stone", (-0.2, -L_c / 2, 0), (0.2, L_c / 2, 0.07), bevel=0.015,
              m=M(((wx0 + wx1) / 2, 0, (zf + zb) / 2 - 0.005), (ang, 0, 0)))
        wo = w.finish(parent=sw, name="SideWall_wall")
        bake_ao(wo, others=[steps], dist=0.3, rays=12)
        return [plain, sw]
    return build


# ---------------------------------------------------------------- gate

def gate_leaf(p, m, w, h):
    bar = sq(0.011)
    # frame
    for path in ([(0, 0.05), (0, h)], [(w, 0.05), (w, h - 0.12)], [(0, 0.08), (w, 0.08)], [(0, h * 0.72), (w, h * 0.72)]):
        p.sweep("Iron", [Vector((path[0][0], 0, path[0][1])), Vector((path[1][0], 0, path[1][1]))], profile=sq(0.016),
                up=(0, 1, 0), m=m, smooth=False)
    # top rail curving up towards the hinge side
    top = [Vector((w * t, 0, h - 0.12 * t * t)) for t in [k / 8 for k in range(9)]]
    p.sweep("Iron", top, profile=sq(0.016), up=(0, 1, 0), m=m, smooth=False)
    # vertical bars with spear points
    nb = int(w / 0.11)
    for k in range(1, nb):
        x = w * k / nb
        t = x / w
        zt = h - 0.12 * t * t
        p.sweep("Iron", [Vector((x, 0, 0.08)), Vector((x, 0, zt + 0.08))], profile=bar, up=(0, 1, 0), m=m, smooth=False)
        p.cyl("Iron", 0.022, 0.07, 4, m=m @ M((x, 0, zt + 0.08)), r2=0.0, smooth=False)
    # C-scrolls in the band between the two upper rails
    for k in range(nb):
        x = w * (k + 0.5) / nb
        zc = h * 0.72 + 0.09
        sc = [Vector((x + 0.035 * math.cos(a) * (1 - 0.25 * a / 6), 0, zc + 0.06 * math.sin(a) * (1 - 0.25 * a / 6)))
              for a in [6 * j / 14 for j in range(15)]]
        p.sweep("Iron", sc, radius=0.006, segs=4, m=m)
    # lock box on the meeting stile
    p.box("Iron", (w - 0.09, -0.03, h * 0.45), (w - 0.01, 0.03, h * 0.45 + 0.14), m=m)


def gate():
    prep()
    rng = random.Random(2)
    p = Part("Piers")
    gap = 1.6
    for s in (-1, 1):
        x = s * (gap / 2 + 0.25)
        p.rbox("Stone", (0.5, 0.5, 2.15), rng, bevel=0.025, jitter=0.006, cuts=1, m=M((x, 0, 0)))
        p.rbox("Stone", (0.62, 0.62, 0.1), rng, bevel=0.02, jitter=0.004, m=M((x, 0, 2.15)))
        p.lathe("Stone", [(0.18, 2.25), (0.2, 2.3), (0.08, 2.36), (0.06, 2.4)], 12, smooth=True, m=M((x, 0, 0)))
        p.sphere("Stone", 0.15, 12, 8, m=M((x, 0, 2.53)))
    # threshold stone
    p.rbox("Stone", (gap, 0.4, 0.06), rng, bevel=0.015, jitter=0.003)
    piers = p.finish(name="Closed_piers")
    bake_ao(piers, dist=0.3, rays=12)
    h = 1.9
    w = gap / 2 - 0.015

    def leaves(name, angle):
        q = Part(name)
        for s in (-1, 1):
            hinge = Vector((s * gap / 2, 0, 0.0))
            # leaf built from hinge towards the centre
            base = Matrix.Translation(hinge) @ Matrix.Rotation(math.radians(-s * angle), 4, "Z")
            if s > 0:
                base = base @ Matrix.Scale(-1, 4, Vector((1, 0, 0)))
            gate_leaf(q, base, w, h)
            for z in (0.25, h - 0.25):
                q.cyl("Iron", 0.02, 0.1, 8, m=M((hinge.x - s * 0.005, 0, z)))
        return q

    roots = []
    for name, ang in (("Closed", 0.0), ("Open", 78.0)):
        nd = node(name)
        if name == "Closed":
            piers.parent = nd
        else:
            instance(piers, "Open_piers", nd)
        q = leaves(name + "_gate", ang)
        go = q.finish(parent=nd, name=name + "_gate")
        # mirrored leaves need their winding put right
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(go.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(go.data)
        bm.free()
        roots.append(nd)
    return roots


# ---------------------------------------------------------------- cafe, planter, cart

def bistro_chair(p, m):
    leg = sq(0.011)
    for (x, y) in ((-0.19, -0.19), (0.19, -0.19), (0.18, 0.17), (-0.18, 0.17)):
        p.sweep("Iron", [Vector((x * 1.08, y * 1.08, 0)), Vector((x, y, 0.45))], profile=leg, up=(1, 0, 0), m=m, smooth=False)
    # seat: wooden slats on an iron ring
    ring = [Vector((0.2 * math.cos(a), 0.2 * math.sin(a), 0.45)) for a in [2 * math.pi * k / 20 for k in range(20)]]
    p.sweep("Iron", ring, radius=0.01, segs=4, closed=True, caps=False, m=m)
    for k in range(5):
        y = -0.16 + k * 0.08
        hw = math.sqrt(max(0.0, 0.205 ** 2 - y * y))
        p.box("WoodPaint", (-hw, y - 0.033, 0.45), (hw, y + 0.033, 0.472), bevel=0.004, m=m)
    # back hoop
    hoop = [Vector((0.18 * math.cos(a), 0.17 + 0.05 * math.sin(a), 0.45 + 0.42 * math.sin(a) ** 0.6))
            for a in [math.pi * k / 14 for k in range(15)]]
    p.sweep("Iron", hoop, radius=0.011, segs=5, m=m)
    p.sweep("Iron", [Vector((-0.15, 0.2, 0.74)), Vector((0.15, 0.2, 0.74))], radius=0.008, segs=4, m=m)
    # leg ring
    ring = [Vector((0.2 * math.cos(a), 0.2 * math.sin(a), 0.18)) for a in [2 * math.pi * k / 16 for k in range(16)]]
    p.sweep("Iron", ring, radius=0.006, segs=4, closed=True, caps=False, m=m)


def cafe_set():
    prep()
    C.set_preview_colour("WoodPaint", (0.20, 0.38, 0.27))
    p = Part("CafeSet")
    # table: marble top on an iron pedestal with three feet
    p.cyl("Marble", 0.35, 0.03, 24, m=M((0, 0, 0.72)), smooth=False)
    p.cyl("Iron", 0.33, 0.015, 24, m=M((0, 0, 0.705)), cap=(True, False))
    p.lathe("Iron", [(0.05, 0.06), (0.03, 0.12), (0.025, 0.6), (0.05, 0.68), (0.08, 0.705)], 12)
    for k in range(3):
        a = 2 * math.pi * k / 3
        foot = [Vector((0.04 * math.cos(a), 0.04 * math.sin(a), 0.1)), Vector((0.2 * math.cos(a), 0.2 * math.sin(a), 0.04)),
                Vector((0.28 * math.cos(a), 0.28 * math.sin(a), 0.012))]
        p.sweep("Iron", foot, profile=sq(0.013), smooth=False)
    bistro_chair(p, M((-0.62, 0.05, 0), (0, 0, -90 + 8)))
    bistro_chair(p, M((0.6, -0.08, 0), (0, 0, 90 - 12)))
    ob = p.finish()
    bake_ao(ob, dist=0.25, rays=12)
    return [ob]


def planter():
    prep()
    rng = random.Random(5)
    p = Part("Planter")
    Lp, Wp, Hp = 1.6, 0.38, 0.34
    # terracotta trough: tapered walls, rim band, two feet
    t = 0.025

    def trough_box(w0, d0, w1, d1, z0, z1, mat, inward=False):
        vs = []
        for (w, d, z) in ((w0, d0, z0), (w1, d1, z1)):
            vs += [(-w / 2, -d / 2, z), (w / 2, -d / 2, z), (w / 2, d / 2, z), (-w / 2, d / 2, z)]
        faces = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        if inward:
            faces = [tuple(reversed(f)) for f in faces]
        p.add(mat, vs, faces, smooth=False)

    trough_box(Lp - 0.08, Wp - 0.08, Lp, Wp, 0.04, Hp - 0.05, "Terracotta")
    p.box("Terracotta", (-Lp / 2 - 0.02, -Wp / 2 - 0.02, Hp - 0.06), (Lp / 2 + 0.02, Wp / 2 + 0.02, Hp), bevel=0.01)
    trough_box(Lp - 2 * t, Wp - 2 * t, Lp - 2 * t, Wp - 2 * t, Hp - 0.1, Hp, "Terracotta", inward=True)
    p.add("Terracotta", [(-(Lp - 0.08) / 2, -(Wp - 0.08) / 2, 0.04), ((Lp - 0.08) / 2, -(Wp - 0.08) / 2, 0.04),
                         ((Lp - 0.08) / 2, (Wp - 0.08) / 2, 0.04), (-(Lp - 0.08) / 2, (Wp - 0.08) / 2, 0.04)],
          [(3, 2, 1, 0)], smooth=False)
    for x in (-Lp / 2 + 0.15, Lp / 2 - 0.15):
        p.box("Terracotta", (x - 0.08, -Wp / 2 + 0.06, 0), (x + 0.08, Wp / 2 - 0.06, 0.04), bevel=0.008)
    # soil
    p.box("Soil", (-Lp / 2 + t, -Wp / 2 + t, Hp - 0.1), (Lp / 2 - t, Wp / 2 - t, Hp - 0.04))
    # geranium clumps: leaves and flower heads
    for k in range(6):
        cx = -Lp / 2 + 0.16 + k * (Lp - 0.32) / 5 + rng.uniform(-0.04, 0.04)
        cy = rng.uniform(-0.05, 0.05)
        for j in range(22):
            a = rng.uniform(0, 2 * math.pi)
            rr = rng.uniform(0.02, 0.16)
            x, y = cx + rr * math.cos(a), cy + rr * math.sin(a) * 0.9
            z = Hp - 0.03 + rng.uniform(0.0, 0.18) * (1 - rr / 0.2)
            s = rng.uniform(0.035, 0.055)
            # rounded, slightly cupped geranium leaf (7-sided fan) on a short stalk
            leaf = [(0, 0, 0.006)] + [(s * math.cos(a), s * math.sin(a) + s * 0.6, 0.012 * (1 - math.cos(a * 2)))
                                      for a in [-0.4 + (math.pi + 0.8) * q / 6 for q in range(7)]]
            fan = [(0, q, q + 1) for q in range(1, 7)]
            p.add("Plant", leaf, fan + [tuple(reversed(f)) for f in fan],
                  M((x, y, z), (rng.uniform(-30, 30), rng.uniform(-30, 30), rng.uniform(0, 360))), True)
        for j in range(3):
            fx, fy = cx + rng.uniform(-0.09, 0.09), cy + rng.uniform(-0.08, 0.08)
            p.sphere("Flower", (0.045, 0.045, 0.035), 7, 4, m=M((fx, fy, Hp + rng.uniform(0.17, 0.27))),
                     deform=lambda d: 1 + 0.25 * C.noise.noise(d * 6))
            p.cyl("Plant", 0.005, 0.18, 4, m=M((fx, fy, Hp - 0.04)), cap=(False, False))
    ob = p.finish()
    bake_ao(ob, dist=0.2, rays=12)
    return [ob]


def cart_wheel(p, m, R=0.48):
    # iron tyre, wooden felloe, 10 spokes, hub
    p.lathe("Iron", [(R - 0.012, -0.03), (R, -0.03), (R, 0.03), (R - 0.012, 0.03)], 32, m=m, smooth=False)
    p.lathe("Wood", [(R - 0.08, -0.028), (R - 0.012, -0.028), (R - 0.012, 0.028), (R - 0.08, 0.028), (R - 0.08, -0.028)],
            32, m=m, smooth=False)
    for k in range(10):
        a = 2 * math.pi * k / 10
        p.sweep("Wood", [Vector((0.07 * math.cos(a), 0.07 * math.sin(a), 0.0)),
                         Vector(((R - 0.07) * math.cos(a), (R - 0.07) * math.sin(a), 0.0))],
                profile=sq(0.016), up=(0, 0, 1), m=m, smooth=False)
    p.lathe("Wood", [(0.0, -0.09), (0.07, -0.08), (0.09, -0.03), (0.09, 0.03), (0.07, 0.08), (0.0, 0.09)], 12, m=m)


def handcart():
    prep()
    p = Part("Handcart")
    R = 0.48
    track = 0.82
    for s in (-1, 1):
        cart_wheel(p, M((s * track / 2, 0.0, R), (0, 90, 0)))
    p.cyl("Iron", 0.03, track + 0.16, 8, m=M((-track / 2 - 0.08, 0, R), (0, 90, 0)))
    # bed: frame rails running forward into shafts, boards, low side boards
    zb = R + 0.06
    for x in (-0.33, 0.33):
        p.box("Wood", (x - 0.035, -1.45, zb), (x + 0.035, 0.55, zb + 0.07), bevel=0.008)
        p.box("Wood", (x - 0.025, -1.55, zb + 0.015), (x + 0.025, -1.43, zb + 0.06), bevel=0.01)   # handle ends
    for y in (-0.6, 0.0, 0.45):
        p.box("Wood", (-0.38, y - 0.03, zb - 0.05), (0.38, y + 0.03, zb), bevel=0.006)
    nb = 6
    for k in range(nb):
        x = -0.36 + k * 0.72 / nb
        p.box("Wood", (x + 0.004, -0.72, zb + 0.07), (x + 0.72 / nb - 0.004, 0.55, zb + 0.095), bevel=0.004)
    for s in (-1, 1):
        p.box("Wood", (s * 0.38 - 0.015, -0.72, zb + 0.095), (s * 0.38 + 0.015, 0.55, zb + 0.24), bevel=0.005)
    p.box("Wood", (-0.38, 0.53, zb + 0.095), (0.38, 0.56, zb + 0.24), bevel=0.005)
    # prop legs at the front keep it level when parked
    for x in (-0.33, 0.33):
        p.box("Wood", (x - 0.025, -0.78, 0.0), (x + 0.025, -0.72, zb), bevel=0.006)
    cart = p.finish(name="Empty_cart")
    bake_ao(cart, dist=0.3, rays=12)
    empty = node("Empty")
    cart.parent = empty
    loaded = node("Loaded")
    instance(cart, "Loaded_cart", loaded)
    q = Part("Load")
    z0 = zb + 0.095
    rng = random.Random(3)
    for (x, y, lvl, rot) in ((0.0, -0.42, 0, 90), (0.0, 0.2, 0, 88), (0.02, -0.12, 1, 93)):
        m = M((x + rng.uniform(-0.02, 0.02), y, z0 + lvl * 0.396 + 0.001), (0, 0, rot))
        RES.crate_body(q, m, bev=0.0)
        RES.crate_lid(q, m, bev=0.0)
    lo = q.finish(parent=loaded, name="Loaded_crates")
    bake_ao(lo, others=[cart], dist=0.25, rays=12)
    return [empty, loaded]


PIECES = [
    Piece("bench_stone", bench_stone, "Stone bench: slab on two stone supports, seat 0.46 m high, 1.65 m long."),
    Piece("bench_wood", bench_wood, "Slatted wooden bench (WoodPaint) on cast-iron side frames with arms, 1.6 m."),
    Piece("lamp_post", lamp_post, "Iron lamp post 3.6 m on a stone plinth, four-sided lantern on top (LampGlow glass)."),
    Piece("lamp_post_arm", lamp_post_arm, "Iron lamp post with one scrolled arm reaching 0.65 m towards -Y and a hanging lantern."),
    Piece("well", well, "Round stone well-head with coping, timber frame, iron pulley, rope and a bucket on the edge."),
    Piece("fountain_basin", fountain_basin, "Free-standing octagonal stone basin, 1.8 m across, centre column with four spouts."),
    Piece("trough", trough, "Stone drinking trough 1.8 m with a spout pillar at the +X end."),
    Piece("steps_3_1200", steps_piece(3, 1.2), "Flight of 3 stone steps, 1.2 m wide (rise 0.16, tread 0.33), rising towards +Y "
          "(away from the front). SideWall: low wall with raking coping on the +X side."),
    Piece("steps_3_2400", steps_piece(3, 2.4), "Flight of 3 stone steps, 2.4 m wide; SideWall variant."),
    Piece("steps_6_1200", steps_piece(6, 1.2), "Flight of 6 stone steps, 1.2 m wide; SideWall variant."),
    Piece("steps_6_2400", steps_piece(6, 2.4), "Flight of 6 stone steps, 2.4 m wide; SideWall variant."),
    Piece("gate", gate, "Wrought-iron double gate (1.6 m opening, scrolls, spear tops) between two stone piers with ball "
          "finials. Closed / Open (leaves swung 78 degrees towards +Y)."),
    Piece("cafe_set", cafe_set, "Cafe table (marble top, iron pedestal) with two bistro chairs."),
    Piece("planter", planter, "Long terracotta planter trough 1.6 m with geraniums (Plant leaves, Flower heads)."),
    Piece("handcart", handcart, "Two-wheeled wooden handcart with iron tyres, shafts towards -Y. Empty / Loaded (three crates)."),
]


def main():
    render_dir = C.run_group("street", PIECES)
    if render_dir:
        C.render_group_sheet(PIECES, os.path.join(render_dir, "street.jpg"), row_width=8.0,
                             res=(1800, 1100), samples=32, per_sheet=8, label_size=0.13)


if __name__ == "__main__":
    main()
