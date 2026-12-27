"""Borgo prop kit: what the furniture maker makes (chunk O16, 28 Dec 2026).

A rush-seated ladder-back chair, a small table with a drawer and a three-legged stool, light enough to be carried through
the town; and the slatted crate a chair travels in, for the store house, the quay and the boats.

Run:  python3 tools/kit/props/furniture.py [--render DIR]
Writes godot/kit/props/furniture/*.glb and godot/data/kit_furniture.json (its own manifest).
Pieces face +Z in Godot (-Y here). "...Over" = upside down, its seat at 0: so it lies on a table.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402
from common import M, Part, Piece, Vector, bake_ao, instance, node  # noqa: E402

C.MANIFEST = os.path.join(C.GODOT, "data", "kit_furniture.json")
C.COLOURS.update({
    "FurnWood": ((0.46, 0.275, 0.155), 0.7, {}),
    "FurnTop": ((0.56, 0.365, 0.215), 0.65, {}),
    "Rush": ((0.76, 0.64, 0.38), 0.95, {}),
    "PackPine": ((0.66, 0.53, 0.36), 0.9, {}),
    "PackStraw": ((0.80, 0.68, 0.38), 0.95, {}),
})
C.SLOT_NOTES.update({
    "FurnWood": "oiled chestnut: legs and rungs of the furniture maker's chairs and tables",
    "FurnTop": "the same wood planed: table top, drawer, stool",
    "Rush": "twisted rush of a chair's seat",
    "PackPine": "rough pine laths of the crate furniture travels in",
    "PackStraw": "the straw in it",
})
SEAT, BACK = 0.44, 0.86


def stick(p, a, b, r=0.009, segs=6, slot="FurnWood", tone=1.0, belly=0.0):
    """A rung from a to b, its ends inside what holds it; belly: thicker in the middle."""
    p.tone = tone
    if belly:
        p.sweep(slot, [a, (Vector(a) + Vector(b)) / 2, b], radius=lambda t: r + belly * (1 - abs(2 * t - 1)), segs=segs, caps=False)
    else:
        p.sweep(slot, [a, b], radius=r, segs=segs, caps=False)
    p.tone = None


def turned(p, x, y, top, rng, segs=8):
    """A front leg: turned, with a foot and two rings."""
    p.tone = rng.uniform(0.9, 1.08)
    p.lathe("FurnWood", [(0.012, 0.0), (0.017, 0.012), (0.014, 0.05), (0.019, 0.17), (0.0165, 0.19), (0.021, 0.205), (0.0165, 0.22),
                         (0.021, 0.33), (0.019, top - 0.01), (0.012, top)], segs, m=M((x, y, 0)), cap_top=True, cap_bottom=True)
    p.tone = None


def rush(p, corners, z):
    """A woven seat: four fans meeting in the middle, each a row of cords, with a rolled edge. corners: front left, front right, back right, back left."""
    mid = sum((Vector((x, y, 0)) for x, y in corners), Vector()) / 4
    rings = [(0.93, -0.022), (1.0, -0.010), (1.0, 0.006), (0.95, 0.015)]
    k = 9
    for i in range(1, k + 1):
        rings.append((0.95 * (1 - i / k) if i < k else 0.0, 0.015 - 0.010 * i / k))
    for s in range(4):
        a, b = Vector((*corners[s], 0)), Vector((*corners[(s + 1) % 4], 0))
        for i in range(len(rings) - 1):
            (r0, z0), (r1, z1) = rings[i], rings[i + 1]
            q = [mid + (a - mid) * r0, mid + (b - mid) * r0, mid + (b - mid) * r1, mid + (a - mid) * r1]
            v = [(q[0].x, q[0].y, z + z0), (q[1].x, q[1].y, z + z0), (q[2].x, q[2].y, z + z1), (q[3].x, q[3].y, z + z1)]
            p.tone = (0.84 if i % 2 else 1.1) * (0.96 if s % 2 else 1.03) if i > 2 else 0.95
            p.add("Rush", v if r1 > 0 else v[:3], [(0, 1, 2, 3)] if r1 > 0 else [(0, 1, 2)])
    p.tone = None


def chair_part(name="ChairWood"):
    rng = random.Random(16)
    p = Part(name)
    fx, bx, fy, by = 0.195, 0.165, -0.18, 0.17
    for sx in (-1, 1):
        turned(p, sx * fx, fy, SEAT + 0.012, rng)
        p.tone = rng.uniform(0.9, 1.05)                                 # a back leg, in one with the back: it leans a little
        p.sweep("FurnWood", [(sx * bx, by + 0.035, 0.0), (sx * bx, by, 0.24), (sx * bx, by, SEAT + 0.02), (sx * (bx + 0.004), by + 0.03, 0.66), (sx * (bx + 0.008), by + 0.075, BACK - 0.02),
                             (sx * (bx + 0.008), by + 0.078, BACK)],
                radius=lambda t: 0.0175 if t < 0.9 else 0.0175 - 0.007 * (t - 0.9) / 0.1, segs=8)
        for z, t in ((0.13, 1.0), (0.27, 0.93)):
            stick(p, (sx * fx, fy, z), (sx * bx, by + (0.016 if z < 0.2 else 0.0), z), tone=t, belly=0.003)
    for z in (0.17, 0.31):
        stick(p, (-fx, fy, z), (fx, fy, z), belly=0.004, tone=1.05)
    stick(p, (-bx, by + 0.004, 0.22), (bx, by + 0.004, 0.22), belly=0.003)
    c = 0.018
    rush(p, [(-fx - c, fy - c), (fx + c, fy - c), (bx + c * 0.6, by - 0.002), (-bx - c * 0.6, by - 0.002)], SEAT)
    for z, h, dy, t in ((0.53, 0.042, 0.010, 0.95), (0.645, 0.048, 0.030, 1.03), (0.765, 0.062, 0.056, 1.0)):   # the ladder: bent laths, the top one arched
        p.tone = t
        n = 6
        front, back, top, under = [], [], [], []
        for i in range(n + 1):
            u = 2 * i / n - 1
            x, y = u * (bx + 0.002), by + dy + 0.022 * (1 - u * u)
            arch = (0.016 if z > 0.7 else 0.006) * (1 - u * u)
            lo, hi = z - 0.2 * arch, z + h + arch
            front.append([(x, y - 0.006, lo), (x, y - 0.006, hi)])
            back.append([(x, y + 0.006, lo), (x, y + 0.006, hi)])
            top.append([(x, y - 0.006, hi), (x, y + 0.006, hi)])
            under.append([(x, y - 0.006, lo), (x, y + 0.006, lo)])
        p.grid("FurnWood", front)
        p.grid("FurnWood", back, flip=True)
        p.grid("FurnWood", top)
        p.grid("FurnWood", under, flip=True)
    p.tone = None
    return p


def taper(p, x, y, top, wide, foot, tone):
    """A square table leg, thinner towards its foot."""
    p.tone = tone
    v = []
    for h, w in ((0.0, foot), (top - 0.12, wide), (top, wide)):
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            v.append((x + sx * w / 2, y + sy * w / 2, h))
    f = [(3, 2, 1, 0)]
    for r in (0, 4):
        f += [(r + i, r + (i + 1) % 4, r + 4 + (i + 1) % 4, r + 4 + i) for i in range(4)]
    p.add("FurnWood", v, f)
    p.tone = None


def table_part():
    p = Part("TableWood")
    w, d, h = 0.60, 0.42, 0.60
    lx, ly = w / 2 - 0.055, d / 2 - 0.05
    for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
        taper(p, sx * lx, sy * ly, h - 0.022, 0.036, 0.022, (0.95, 1.05, 0.9, 1.0)[i])
    a0, a1 = h - 0.115, h - 0.022
    p.tone = 0.93
    p.box("FurnWood", (-lx, ly - 0.004, a0), (lx, ly + 0.012, a1))
    p.box("FurnWood", (-lx, -ly - 0.010, a0), (lx, -ly + 0.006, a1))
    for sx in (-1, 1):
        p.box("FurnWood", (sx * lx - 0.008, -ly, a0), (sx * lx + 0.008, ly, a1))
    p.tone = 1.02
    p.box("FurnTop", (-0.15, -ly - 0.020, a0 + 0.012), (0.15, -ly - 0.008, a1 - 0.010), bevel=0.003)     # the drawer
    p.lathe("FurnWood", [(0.006, 0.0), (0.006, 0.01), (0.013, 0.016), (0.011, 0.026), (0.0, 0.029)], 8, m=M((0, -ly - 0.019, (a0 + a1) / 2), (90, 0, 0)))
    for k in range(3):                                                  # the top: three boards
        p.tone = (0.94, 1.06, 1.0)[k]
        p.box("FurnTop", (-w / 2, -d / 2 + k * d / 3 + 0.0008, h - 0.022), (w / 2, -d / 2 + (k + 1) * d / 3 - 0.0008, h), bevel=0.003)
    p.tone = None
    return p


def stool_part():
    p = Part("StoolWood")
    h, r = 0.40, 0.145
    p.lathe("FurnTop", [(0.0, h - 0.034), (r - 0.012, h - 0.034), (r, h - 0.026), (r, h - 0.008), (r - 0.008, h), (0.04, h - 0.006), (0.0, h - 0.006)], 16)
    legs = []
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.5
        top, foot = Vector((0.085 * math.cos(a), 0.085 * math.sin(a), h - 0.03)), Vector((0.155 * math.cos(a), 0.155 * math.sin(a), 0.0))
        p.tone = (0.95, 1.05, 0.9)[k]
        p.sweep("FurnWood", [foot, foot.lerp(top, 0.5), top], radius=lambda t: 0.012 + 0.012 * min(t, 1 - t) * 2 + 0.004 * t, segs=8)
        legs.append((foot, top))
    for k in range(3):
        t = 0.36 + 0.09 * k
        stick(p, legs[k][0].lerp(legs[k][1], t), legs[(k + 1) % 3][0].lerp(legs[(k + 1) % 3][1], t), r=0.008, belly=0.003)
    p.tone = None
    return p


def furniture():
    out = []
    for name, part, seat, both in (("Chair", chair_part, SEAT + 0.015, True), ("Table", table_part, 0.6, False), ("Stool", stool_part, 0.40, True)):
        n = node(name)
        ob = part().finish(parent=n)
        bake_ao(ob, ground=False, dist=0.22, rays=24, strength=0.85)
        out.append(n)
        if both:
            over = node(name + "Over")
            instance(ob, name + "OverWood", over, M((0, 0, seat), (180, 0, 0)))
            out.append(over)
    return out


def furniture_crate():
    """A chair in a crate of laths, in straw: its back stands out over the rim, so that one sees what it is."""
    rng = random.Random(3)
    w, d, h = 0.60, 0.52, 0.50
    p = Part("CrateLaths")
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.tone = rng.uniform(0.88, 1.05)
            x, y = sx * (w / 2 - 0.022), sy * (d / 2 - 0.022)
            p.box("PackPine", (x - 0.02, y - 0.02, 0), (x + 0.02, y + 0.02, h + 0.02), bevel=0.003)
    for k, z in enumerate((0.03, 0.19, 0.35)):
        for s in (-1, 1):
            hi = z + (0.085 if k < 2 else 0.10)
            p.tone = rng.uniform(0.86, 1.12)
            y = s * (d / 2 + 0.006)
            p.box("PackPine", (-w / 2 - rng.uniform(0, 0.012), y - 0.008, z), (w / 2 + rng.uniform(0, 0.012), y + 0.008, hi), bevel=0.002)
            p.tone = rng.uniform(0.86, 1.12)
            x = s * (w / 2 + 0.006)
            p.box("PackPine", (x - 0.008, -d / 2 + 0.002, z), (x + 0.008, d / 2 - 0.002, hi), bevel=0.002)
    for k in range(4):
        p.tone = rng.uniform(0.8, 1.0)
        y0 = -d / 2 + 0.01 + k * (d - 0.02) / 4
        p.box("PackPine", (-w / 2 + 0.01, y0 + 0.004, 0.012), (w / 2 - 0.01, y0 + (d - 0.02) / 4 - 0.004, 0.028))
    n = 9                                                               # the straw, heaped up unevenly round the legs, and some of it hanging out between the laths
    rows = []
    for i in range(n + 1):
        rows.append([])
        for j in range(n + 1):
            x, y = (i / n - 0.5) * (w - 0.02), (j / n - 0.5) * (d - 0.02)
            rows[-1].append((x, y, 0.24 + 0.05 * C.noise.noise(Vector((x * 9, y * 9, 1.7))) + rng.uniform(-0.012, 0.012)))
    p.tone = 0.9
    p.grid("PackStraw", rows, smooth=False)
    for k in range(46):
        a, up = rng.uniform(0, 2 * math.pi), rng.uniform(-0.3, 0.7)
        x, y = rng.uniform(-w / 2 + 0.05, w / 2 - 0.05), rng.uniform(-d / 2 + 0.05, d / 2 - 0.05)
        if k > 26:                                                      # at the edge, out through the gaps
            side = rng.randrange(4)
            x, y = ((rng.uniform(-0.24, 0.24), (d / 2 - 0.03) * (1 if side else -1)), ((w / 2 - 0.03) * (1 if side - 2 else -1), rng.uniform(-0.2, 0.2)))[side > 1]
            a, up = math.atan2(y if side < 2 else 0, x if side > 1 else 0) + rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.1)
        z = rng.choice((0.155, 0.31)) if k > 26 else 0.25
        L, c = rng.uniform(0.05, 0.085) if k > 26 else rng.uniform(0.07, 0.14), 0.004
        e = Vector((math.cos(a) * math.cos(up), math.sin(a) * math.cos(up), math.sin(up))) * L
        s = Vector((-math.sin(a), math.cos(a), 0)) * c
        o = Vector((x, y, z))
        p.tone = rng.uniform(0.85, 1.2)
        p.add("PackStraw", [o - s, o + s, o + e, o + Vector((0, 0, c * 2))], [(0, 1, 2), (1, 3, 2), (3, 0, 2)])
    p.tone = None
    crate = p.finish()
    ch = chair_part("CrateChair").finish(parent=crate)             # (one piece with the crate: two side by side would be two forms of it)
    ch.matrix_basis = M((0, -0.01, 0.03), (0, 0, 0))
    bake_ao(crate, others=[ch], ground=True, dist=0.3, rays=20)
    bake_ao(ch, others=[crate], ground=False, dist=0.3, rays=20)
    return [crate]


PIECES = [
    Piece("furniture", furniture, "What the furniture maker makes: a rush-seated chair, a small table with a drawer, a three-legged stool; ...Over: upside down, its seat at 0, to lie on a table."),
    Piece("furniture_crate", furniture_crate, "A chair packed in straw in a crate of pine laths, its back out over the rim: for store house, quay and boats."),
]


if __name__ == "__main__":
    out = C.run_group("furniture", PIECES)
    if out:
        C.render_group_sheet(PIECES, os.path.join(out, "furniture.jpg"), row_width=5.0, res=(1500, 900), samples=24)
