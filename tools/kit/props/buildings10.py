"""Borgo buildings pack 10 (17 Dec 2026, plans Z2 and Z3): placeholder boatyards. Made the same way as packs 2 to 9.

From Adam's pictures (docs/reference/placeholder-models/z2-*.jpg, z3-*.jpg, made with Gemini). Looks only.

  boatyard_shed    Small (Z2): an open stone shed, 6 x 4 m, a tiled roof on two timber posts across its open front,
                   a workbench and tools inside. Big (Z3): a bigger workshop, 8 x 5 m, open-fronted, a rack of timber.
  boat_frame       Gozzo (Z2): a half-built gozzo on props, 6 m: keel, stem and stern posts, bare ribs, the lowest
                   three planks on. Tartana (Z3): a broader half-built tartana, 9 m, open (no deck house, no mast),
                   more planks on.
  boatyard_props   Timber, Sawhorses, Barrels, Rope, Winch, Shavings: one per child node.

The ramp and the launch rails are not in these models: the game lays them down the real shore (plot_field.gd).
Blender axes: X right, front faces -Y (= +Z in Godot), Z up. Run: python3 tools/kit/props/buildings10.py
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buildings3 as B3  # noqa: E402,F401
from buildings2 import B, C, BPart, rod  # noqa: E402
from common import M  # noqa: E402
import bpy  # noqa: E402

PI = math.pi
GROUP = "buildings10"
MANIFEST = os.path.join(C.GODOT, "data", "kit_buildings10.json")


def _shed(p, rng, L, D, H, rack):
    T = 0.45
    # back and two side walls of rubble stone with plaster patches; open front (-Y)
    p.box("BldRubble", (-L / 2, D / 2 - T, 0), (L / 2, D / 2, H), bevel=0.03)
    for sx in (-1, 1):
        p.box("BldRubble", (sx * L / 2 - (T if sx > 0 else 0), -D / 2, 0), (sx * L / 2 + (0 if sx > 0 else T), D / 2, H), bevel=0.03)
        B.quoins(p, "BldStone", sx * L / 2, -D / 2, -sx, 1, 0.0, H, rng)
    for k in range(4):
        x = rng.uniform(-L / 2 + 0.5, L / 2 - 0.5)
        z = rng.uniform(0.6, H - 0.6)
        p.box("BldPlasterCream", (x - 0.5, D / 2 - T - 0.02, z - 0.35), (x + 0.5, D / 2 - T + 0.01, z + 0.35))
    # posts and the beam across the open front
    for x in (-L / 6, L / 6):
        p.box("BldTimber", (x - 0.11, -D / 2 + 0.05, 0), (x + 0.11, -D / 2 + 0.27, H), bevel=0.01)
        B.beam(p, "BldTimber", (x, -D / 2 + 0.16, H - 0.7), (x + 0.6, -D / 2 + 0.16, H - 0.05), 0.08)
        B.beam(p, "BldTimber", (x, -D / 2 + 0.16, H - 0.7), (x - 0.6, -D / 2 + 0.16, H - 0.05), 0.08)
    p.box("BldTimber", (-L / 2, -D / 2 + 0.02, H - 0.05), (L / 2, -D / 2 + 0.3, H + 0.18))
    # the roof: two tiled slopes, the ridge along X
    rise = D * 0.32
    for sy in (-1, 1):
        y0, y1 = sy * (D / 2 + 0.45), 0.0
        pts = [(-L / 2 - 0.3, y0, H + 0.1), (L / 2 + 0.3, y0, H + 0.1), (L / 2 + 0.3, y1, H + 0.1 + rise), (-L / 2 - 0.3, y1, H + 0.1 + rise)]
        f = [(0, 1, 2, 3)] if sy < 0 else [(3, 2, 1, 0)]
        p.add("BldCoppo", pts, f)
        p.add("BldTimberDark", [(x, y, z - 0.06) for x, y, z in pts], [tuple(reversed(f[0]))])
        for k in range(int(L / 0.32)):                    # rows of round tiles, as lines of half-rods
            x = -L / 2 - 0.15 + k * 0.32
            rod(p, "BldCoppo", (x, y0, H + 0.16), (x, y1, H + 0.16 + rise), 0.07, segs=5)
    rod(p, "BldCoppo", (-L / 2 - 0.3, 0, H + 0.14 + rise), (L / 2 + 0.3, 0, H + 0.14 + rise), 0.12, segs=6)
    for sx in (-1, 1):                                    # gable ends of stone
        x = sx * L / 2 - (T if sx > 0 else 0)
        p.add("BldRubble", [(sx * L / 2, -D / 2, H), (sx * L / 2, D / 2, H), (sx * L / 2, 0, H + rise)], [(0, 1, 2), (2, 1, 0)])
    # inside: a workbench, tools on the back wall, a ladder
    p.box("BldTimber", (-L / 2 + 0.6, D / 2 - T - 0.8, 0.85), (-L / 2 + 2.4, D / 2 - T - 0.1, 0.92))
    for x in (-L / 2 + 0.7, -L / 2 + 2.3):
        for y in (D / 2 - T - 0.7, D / 2 - T - 0.2):
            p.box("BldTimber", (x - 0.04, y - 0.04, 0), (x + 0.04, y + 0.04, 0.85))
    p.box("BldTimberDark", (-L / 2 + 0.7, D / 2 - T - 0.04, 1.4), (-L / 2 + 2.2, D / 2 - T, 1.55))
    for k in range(5):
        x = -L / 2 + 0.85 + k * 0.3
        p.box("BldIron", (x - 0.02, D / 2 - T - 0.07, 1.05), (x + 0.02, D / 2 - T - 0.04, 1.5))
    for sx in (-0.2, 0.2):
        rod(p, "BldTimber", (L / 2 - T - 0.6 + sx, D / 2 - T - 0.5, 0), (L / 2 - T - 0.6 + sx, D / 2 - T - 0.1, 2.6), 0.03, segs=5)
    for k in range(7):
        z = 0.3 + k * 0.33
        f = z / 2.6
        rod(p, "BldTimber", (L / 2 - T - 0.8, D / 2 - T - 0.5 + 0.4 * f, z), (L / 2 - T - 0.4, D / 2 - T - 0.5 + 0.4 * f, z), 0.02, segs=4)
    if rack:                                              # a rack of timber along the back wall
        for z in (1.2, 2.0):
            p.box("BldTimber", (-L / 2 + 3.0, D / 2 - T - 0.9, z), (L / 2 - 1.2, D / 2 - T - 0.1, z + 0.06))
            for k in range(6):
                y = D / 2 - T - 0.85 + k * 0.13
                p.box("BldTimber", (-L / 2 + 3.1, y, z + 0.06), (L / 2 - 1.3, y + 0.11, z + 0.15))
        for x in (-L / 2 + 3.1, L / 2 - 1.3):
            p.box("BldTimber", (x - 0.05, D / 2 - T - 0.9, 0), (x + 0.05, D / 2 - T - 0.8, 2.1))


def boatyard_shed(parent, rng):
    out = {}
    for name, L, D, H, rack in (("Small", 6.0, 4.0, 2.7, False), ("Big", 8.0, 5.0, 3.2, True)):
        p = BPart(name)
        _shed(p, rng, L, D, H, rack)
        out[name] = B.finish(p, C.node(name, parent), rng, name + "_mesh")
    return out


def _frame(p, rng, L, W, Dp, planks, z0):
    """A hull along X on its keel at height z0: half-width W, depth Dp."""
    n = int(L / 0.42)
    half = lambda t: W * max(0.0, 1 - abs(t) ** 2.2) ** 0.5          # t in -1..1 along the boat
    sheer = lambda t: z0 + Dp + 0.25 * abs(t) ** 2
    p.box("BldTimberDark", (-L / 2, -0.07, z0 - 0.12), (L / 2, 0.07, z0 + 0.06))     # the keel
    for sx in (-1, 1):                                   # stem and stern posts, curving up
        pts = [(sx * (L / 2 - 0.25 + 0.3 * math.sin(a)), 0, z0 + (Dp + 0.5) * (1 - math.cos(a))) for a in [k * PI / 2 / 6 for k in range(7)]]
        p.sweep("BldTimberDark", pts, radius=0.07, segs=5)
    for i in range(1, n):                                # the ribs
        t = -1 + 2 * i / n
        x = t * L / 2
        w = half(t)
        if w < 0.12:
            continue
        top = sheer(t)
        # simpler: a U from one gunwale down to the keel and up the other side
        u = []
        for k in range(11):
            s = -1 + 2 * k / 10
            u.append((x, w * s, z0 + 0.05 + (top - z0) * abs(s) ** 1.6))
        u = [(x, -w * 1.02, top + 0.18)] + u + [(x, w * 1.02, top + 0.18)]
        p.sweep("BldTimber", u, radius=0.026, segs=4)
    for side in (-1, 1):                                 # the planks that are on: the lowest strakes and the gunwale
        for s_ in [0.0 + 0.11 * k for k in range(planks)] + [0.98]:
            rows = []
            for i in range(0, 25):
                t = -0.97 + 1.94 * i / 24
                w = half(t)
                top = sheer(t)
                y = side * w * s_
                z = z0 + 0.05 + (top - z0) * s_ ** 1.6
                rows.append([(t * L / 2, y, z), (t * L / 2, side * w * (s_ + 0.11), z0 + 0.05 + (top - z0) * min(1, s_ + 0.11) ** 1.6)])
            p.grid("BldTimber", rows, flip=side > 0)
    # props and the cradle under it
    for k in range(4):
        x = -L / 2 + L * (k + 0.5) / 4
        w = half(2 * x / L)
        for sy in (-1, 1):
            rod(p, "BldTimber", (x, sy * (w + 0.5), 0), (x, sy * w * 0.85, z0 + Dp * 0.5), 0.05, segs=5)
        p.box("BldTimber", (x - 0.12, -0.5, 0), (x + 0.12, 0.5, z0 - 0.12), bevel=0.01)


def boat_frame(parent, rng):
    out = {}
    for name, L, W, Dp, planks, z0 in (("Gozzo", 6.0, 1.05, 0.85, 5, 0.55), ("Tartana", 9.0, 1.6, 1.25, 6, 0.6)):
        p = BPart(name)
        _frame(p, rng, L, W, Dp, planks, z0)
        out[name] = B.finish(p, C.node(name, parent), rng, name + "_mesh")
    return out


def boatyard_props(parent, rng):
    out = {}
    def done(p, name):
        out[name] = B.finish(p, C.node(name, parent), rng, name + "_mesh")
    p = BPart("Timber")                                  # a stack of sawn planks on bearers
    for x in (-1.0, 0.0, 1.0):
        p.box("BldTimberDark", (x - 0.06, -0.45, 0), (x + 0.06, 0.45, 0.1))
    for lay in range(5):
        for k in range(4 - lay % 2):
            y = -0.4 + k * 0.24 + (0.12 if lay % 2 else 0)
            p.tone = 1 + rng.uniform(-0.1, 0.08)
            p.box("BldTimber", (-1.4, y, 0.1 + lay * 0.09), (1.4 + rng.uniform(-0.2, 0.2), y + 0.21, 0.18 + lay * 0.09), bevel=0.006)
    p.tone = None
    done(p, "Timber")
    p = BPart("Sawhorses")                               # two sawhorses with a plank and a saw
    for x in (-0.6, 0.6):
        p.box("BldTimber", (x - 0.06, -0.35, 0.7), (x + 0.06, 0.35, 0.78))
        for sy in (-0.3, 0.3):
            for sx in (-1, 1):
                rod(p, "BldTimber", (x + sx * 0.18, sy, 0), (x, sy * 0.9, 0.72), 0.025, segs=4)
    p.box("BldTimber", (-0.9, -0.12, 0.78), (0.9, 0.12, 0.83))
    p.box("BldIron", (0.1, 0.15, 0.83), (0.55, 0.16, 0.95))
    done(p, "Sawhorses")
    p = BPart("Barrels")
    for (x, y) in ((0, 0), (0.6, 0.15)):
        B.barrel(p, M((x, y, 0)), rng, h=0.75, r=0.25)
    done(p, "Barrels")
    p = BPart("Rope")                                    # a coil of rope
    for k in range(4):
        r = 0.32 - 0.05 * k
        pts = [(r * math.cos(a), r * math.sin(a), 0.03 + 0.035 * k) for a in [2 * PI * j / 16 for j in range(17)]]
        p.sweep("BldRope", pts, radius=0.025, segs=5)
    done(p, "Rope")
    p = BPart("Winch")                                   # a hand winch on an A-frame
    for sx in (-0.35, 0.35):
        rod(p, "BldTimber", (sx, -0.4, 0), (sx, 0, 0.9), 0.05, segs=5)
        rod(p, "BldTimber", (sx, 0.4, 0), (sx, 0, 0.9), 0.05, segs=5)
    p.box("BldTimber", (-0.45, -0.45, 0), (0.45, -0.35, 0.08))
    p.box("BldTimber", (-0.45, 0.35, 0), (0.45, 0.45, 0.08))
    p.cyl("BldTimber", 0.12, 0.6, segs=10, m=M((-0.3, 0, 0.85), (0, PI / 2, 0)))
    p.cyl("BldRope", 0.14, 0.4, segs=10, m=M((-0.2, 0, 0.85), (0, PI / 2, 0)))
    rod(p, "BldIron", (0.35, 0, 0.85), (0.5, 0, 0.85), 0.02, segs=4)
    rod(p, "BldIron", (0.5, 0, 0.85), (0.5, 0, 0.6), 0.015, segs=4)
    rod(p, "BldTimber", (0.5, 0, 0.6), (0.65, 0, 0.6), 0.03, segs=4)
    done(p, "Winch")
    p = BPart("Shavings")                                # curls of wood on the ground
    for k in range(26):
        x, y = rng.uniform(-0.7, 0.7), rng.uniform(-0.5, 0.5)
        a = rng.uniform(0, PI)
        pts = [(x + 0.05 * math.cos(a + t), y + 0.05 * math.sin(a + t), 0.01 + 0.015 * t) for t in (0, 1, 2, 3)]
        p.sweep("BldSand", pts, radius=0.01, segs=3)
    done(p, "Shavings")
    return out


PIECES = [
    ("boatyard_shed", boatyard_shed, dict(desc="Placeholder boatyard shed: open stone shed with a tiled roof. Small (Z2) 6 x 4 m; Big (Z3) 8 x 5 m with a timber rack.",
                                          pivot="middle of the floor at ground level; the open side faces +Z", ground=True, ao_dist=0.6,
                                          variant_desc={"Small": "Z2 shed, 6 x 4 m", "Big": "Z3 workshop, 8 x 5 m"})),
    ("boat_frame", boat_frame, dict(desc="A half-built boat on props: keel, posts, bare ribs and the lowest planks. Gozzo 6 m (Z2); Tartana 9 m, open (Z3). Along X.",
                                    pivot="middle of the keel at ground level", ground=True, ao_dist=0.5,
                                    variant_desc={"Gozzo": "half-built gozzo", "Tartana": "half-built tartana, no deck house, no mast"})),
    ("boatyard_props", boatyard_props, dict(desc="Boatyard props, one per child node.", pivot="each child: its own foot at ground level",
                                            ground=True, ao_dist=0.3,
                                            variant_desc={k: k.lower() for k in ("Timber", "Sawhorses", "Barrels", "Rope", "Winch", "Shavings")})),
]


def main():
    import buildings9 as B9
    B9.PIECES[:] = PIECES
    B9.MANIFEST = MANIFEST
    B9.GROUP = GROUP
    B9.main()


if __name__ == "__main__":
    main()
